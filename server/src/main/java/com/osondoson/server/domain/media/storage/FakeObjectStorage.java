package com.osondoson.server.domain.media.storage;

import java.time.Clock;
import java.time.Instant;
import java.util.Map;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;

/**
 * 로컬 개발과 테스트용. 파일을 저장하지 않고, 올렸다고 치고(exists는 늘 true) 가짜 주소를 준다.
 * 로컬에서 실제 사진을 보려면 MinIO를 띄우고 storage.type=s3로 바꾼다.
 */
@Component
@ConditionalOnProperty(name = "storage.type", havingValue = "fake")
public class FakeObjectStorage implements ObjectStorage {

  private static final String BASE = "http://localhost:9000/fake-storage/";

  private final StorageProperties properties;
  private final Clock clock;

  public FakeObjectStorage(StorageProperties properties, Clock clock) {
    this.properties = properties;
    this.clock = clock;
  }

  /** 가짜 업로드 주소. 앱이 여기에 올려도 실패하지만 서버 흐름(attach 등)은 끝까지 돈다. */
  @Override
  public PresignedUpload presignUpload(String key, String contentType, long sizeBytes) {
    return new PresignedUpload(
        BASE + key, "PUT", Map.of("Content-Type", contentType), Instant.now(clock).plus(properties.uploadUrlTtl()));
  }

  /** 가짜 내려받기 주소. */
  @Override
  public String presignDownload(String key) {
    return BASE + key;
  }

  /** 늘 올라간 것으로 본다. 그래야 테스트에서 attach가 통과한다. */
  @Override
  public boolean exists(String key) {
    return true;
  }

  @Override
  public void delete(String key) {
    // 저장한 것이 없어서 지울 것도 없다.
  }
}
