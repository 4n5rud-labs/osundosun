package com.osondoson.server.domain.media;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.osondoson.server.domain.media.storage.ObjectStorage.PresignedUpload;
import com.osondoson.server.domain.media.storage.S3ObjectStorage;
import com.osondoson.server.domain.media.storage.StorageProperties;
import java.time.Clock;
import java.time.Duration;
import org.junit.jupiter.api.Test;

/** 서명은 네트워크 없이 만들어지니, 주소 모양만 본다. */
class S3ObjectStorageTest {

  private static StorageProperties properties(String endpoint, String accessKey) {
    return new StorageProperties(
        "s3", "osondoson-photos", "auto", endpoint, accessKey, "test-secret", false,
        Duration.ofMinutes(15), Duration.ofHours(1));
  }

  @Test
  void presignsUploadAndDownloadForGcsEndpoint() {
    S3ObjectStorage storage = new S3ObjectStorage(
        properties("https://storage.googleapis.com", "GOOGTESTKEY"), Clock.systemUTC());

    PresignedUpload upload = storage.presignUpload("families/f/a.jpg", "image/jpeg", 1234);
    assertThat(upload.url())
        .startsWith("https://osondoson-photos.storage.googleapis.com/families/f/a.jpg?")
        .contains("X-Amz-Signature=")
        .contains("X-Amz-Expires=900");
    assertThat(upload.method()).isEqualTo("PUT");
    assertThat(upload.headers()).containsEntry("Content-Type", "image/jpeg");

    assertThat(storage.presignDownload("families/f/a.jpg"))
        .contains("X-Amz-Expires=3600")
        .contains("X-Amz-Credential=GOOGTESTKEY");
  }

  @Test
  void failsFastWithoutKeys() {
    assertThatThrownBy(() -> new S3ObjectStorage(properties("", ""), Clock.systemUTC()))
        .isInstanceOf(IllegalStateException.class)
        .hasMessageContaining("S3_ACCESS_KEY");
  }
}
