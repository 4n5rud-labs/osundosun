package com.osondoson.server.domain.media.storage;

import java.time.Duration;
import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * 사진 저장소. type이 s3면 S3 호환 저장소를 쓴다(AWS S3, GCS 상호 운용 모드, MinIO).
 * endpoint를 비우면 AWS S3이고, GCS면 https://storage.googleapis.com, MinIO면 그 주소를 넣는다.
 * type이 fake면 파일을 실제로 저장하지 않는다(로컬 개발과 테스트용).
 */
@ConfigurationProperties("storage")
public record StorageProperties(
    String type,
    String bucket,
    String region,
    String endpoint,
    String accessKey,
    String secretKey,
    boolean pathStyle,
    Duration uploadUrlTtl,
    Duration downloadUrlTtl
) {

  public StorageProperties {
    if (type == null || type.isBlank()) {
      type = "s3";
    }
    if (uploadUrlTtl == null) {
      uploadUrlTtl = Duration.ofMinutes(15);
    }
    if (downloadUrlTtl == null) {
      downloadUrlTtl = Duration.ofHours(1);
    }
  }
}
