package com.osondoson.server.domain.app;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * 스토어 없이 APK로 나눠 주므로, 앱이 켜질 때 이 값을 보고 업데이트를 안내한다.
 * minVersion보다 낮으면 업데이트해야만 쓸 수 있고, latestVersion보다 낮으면 권하기만 한다.
 */
@ConfigurationProperties("app.release")
public record AppReleaseProperties(
    String latestVersion,
    String minVersion,
    String downloadUrl,
    String releaseNotes
) {

  public AppReleaseProperties {
    if (latestVersion == null || latestVersion.isBlank()) {
      latestVersion = "1.0.0";
    }
    if (minVersion == null || minVersion.isBlank()) {
      minVersion = "1.0.0";
    }
    if (releaseNotes == null) {
      releaseNotes = "";
    }
  }
}
