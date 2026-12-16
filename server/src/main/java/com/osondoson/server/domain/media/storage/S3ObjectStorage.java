package com.osondoson.server.domain.media.storage;

import java.net.URI;
import java.time.Clock;
import java.time.Instant;
import java.util.Map;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;
import software.amazon.awssdk.auth.credentials.AwsBasicCredentials;
import software.amazon.awssdk.auth.credentials.StaticCredentialsProvider;
import software.amazon.awssdk.http.urlconnection.UrlConnectionHttpClient;
import software.amazon.awssdk.core.checksums.RequestChecksumCalculation;
import software.amazon.awssdk.core.checksums.ResponseChecksumValidation;
import software.amazon.awssdk.regions.Region;
import software.amazon.awssdk.services.s3.S3Client;
import software.amazon.awssdk.services.s3.S3Configuration;
import software.amazon.awssdk.services.s3.model.DeleteObjectRequest;
import software.amazon.awssdk.services.s3.model.GetObjectRequest;
import software.amazon.awssdk.services.s3.model.HeadObjectRequest;
import software.amazon.awssdk.services.s3.model.NoSuchKeyException;
import software.amazon.awssdk.services.s3.model.PutObjectRequest;
import software.amazon.awssdk.services.s3.model.S3Exception;
import software.amazon.awssdk.services.s3.presigner.S3Presigner;
import software.amazon.awssdk.services.s3.presigner.model.GetObjectPresignRequest;
import software.amazon.awssdk.services.s3.presigner.model.PresignedPutObjectRequest;
import software.amazon.awssdk.services.s3.presigner.model.PutObjectPresignRequest;

/**
 * S3 호환 저장소(AWS S3, GCS 상호 운용 모드, MinIO). storage.type이 비었거나 s3면 이것을 쓴다.
 * HTTP 클라이언트를 Netty나 Apache 대신 JDK UrlConnection으로 둔 이유: 의존성과 메모리를 줄이려는 것이다. 요청이 적은 가족 앱이라 성능 차이는 없다.
 */
@Component
@ConditionalOnProperty(name = "storage.type", havingValue = "s3", matchIfMissing = true)
public class S3ObjectStorage implements ObjectStorage {

  private static final int NOT_FOUND = 404;

  private final StorageProperties properties;
  private final S3Client client;
  private final S3Presigner presigner;
  private final Clock clock;

  /**
   * 키가 없으면 서버가 뜨지 않게 생성자에서 막는다(사진 기능이 조용히 깨진 채로 도는 것보다 낫다).
   * endpoint를 넣으면 AWS 대신 그 주소로 보낸다. MinIO는 path-style이 필요해서 S3_PATH_STYLE로 켠다.
   * Cloudflare R2: S3_ENDPOINT=https://<계정 ID>.r2.cloudflarestorage.com, S3_REGION=auto (deploy/README.md 8장).
   *
   * <p>체크섬을 WHEN_REQUIRED로 둔 이유: AWS SDK 2.30부터 모든 요청에 CRC32 체크섬 헤더를 기본으로 붙이는데,
   * R2와 GCS 같은 S3 호환 저장소는 이 헤더를 일부만 알아들어 요청이 거절될 수 있다. 꼭 필요한 요청에만 붙인다.
   */
  public S3ObjectStorage(StorageProperties properties, Clock clock) {
    requireText(properties.bucket(), "S3_BUCKET");
    requireText(properties.region(), "S3_REGION");
    requireText(properties.accessKey(), "S3_ACCESS_KEY");
    requireText(properties.secretKey(), "S3_SECRET_KEY");
    this.properties = properties;
    this.clock = clock;
    StaticCredentialsProvider credentials = StaticCredentialsProvider.create(
        AwsBasicCredentials.create(properties.accessKey(), properties.secretKey()));
    S3Configuration s3Configuration = S3Configuration.builder()
        .pathStyleAccessEnabled(properties.pathStyle())
        .build();
    Region region = Region.of(properties.region());
    var clientBuilder = S3Client.builder()
        .region(region)
        .credentialsProvider(credentials)
        .httpClientBuilder(UrlConnectionHttpClient.builder())
        .requestChecksumCalculation(RequestChecksumCalculation.WHEN_REQUIRED)
        .responseChecksumValidation(ResponseChecksumValidation.WHEN_REQUIRED)
        .serviceConfiguration(s3Configuration);
    var presignerBuilder = S3Presigner.builder()
        .region(region)
        .credentialsProvider(credentials)
        .serviceConfiguration(s3Configuration);
    if (properties.endpoint() != null && !properties.endpoint().isBlank()) {
      URI endpoint = URI.create(properties.endpoint());
      clientBuilder.endpointOverride(endpoint);
      presignerBuilder.endpointOverride(endpoint);
    }
    this.client = clientBuilder.build();
    this.presigner = presignerBuilder.build();
  }

  /** PUT 업로드 주소를 서명한다. Content-Type과 Content-Length를 서명에 넣어서, 앱이 다른 형식이나 더 큰 파일을 올리면 저장소가 거절한다. */
  @Override
  public PresignedUpload presignUpload(String key, String contentType, long sizeBytes) {
    PutObjectRequest put = PutObjectRequest.builder()
        .bucket(properties.bucket())
        .key(key)
        .contentType(contentType)
        .contentLength(sizeBytes)
        .build();
    PresignedPutObjectRequest presigned = presigner.presignPutObject(PutObjectPresignRequest.builder()
        .signatureDuration(properties.uploadUrlTtl())
        .putObjectRequest(put)
        .build());
    Map<String, String> headers = Map.of("Content-Type", contentType);
    return new PresignedUpload(
        presigned.url().toString(), "PUT", headers, Instant.now(clock).plus(properties.uploadUrlTtl()));
  }

  /** GET 내려받기 주소를 서명한다(기본 1시간). 버킷은 비공개로 두고 주소로만 보여 준다. */
  @Override
  public String presignDownload(String key) {
    GetObjectRequest get = GetObjectRequest.builder().bucket(properties.bucket()).key(key).build();
    return presigner.presignGetObject(GetObjectPresignRequest.builder()
            .signatureDuration(properties.downloadUrlTtl())
            .getObjectRequest(get)
            .build())
        .url()
        .toString();
  }

  /** HEAD로 파일이 있는지 본다. GCS는 없는 키에 NoSuchKey 대신 404 S3Exception을 줘서 둘 다 받는다. */
  @Override
  public boolean exists(String key) {
    try {
      client.headObject(HeadObjectRequest.builder().bucket(properties.bucket()).key(key).build());
      return true;
    } catch (NoSuchKeyException exception) {
      return false;
    } catch (S3Exception exception) {
      if (exception.statusCode() == NOT_FOUND) {
        return false;
      }
      throw exception;
    }
  }

  /** 파일을 지운다. 없는 키를 지워도 S3는 에러를 내지 않는다. */
  @Override
  public void delete(String key) {
    client.deleteObject(DeleteObjectRequest.builder().bucket(properties.bucket()).key(key).build());
  }

  /** 빠진 환경변수 이름을 알려 주며 시작을 멈춘다. */
  private static void requireText(String value, String env) {
    if (value == null || value.isBlank()) {
      throw new IllegalStateException(env + " 환경변수가 없습니다. 사진 저장소 설정을 넣어 주세요.");
    }
  }
}
