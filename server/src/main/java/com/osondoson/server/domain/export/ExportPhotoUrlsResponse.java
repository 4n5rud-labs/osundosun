package com.osondoson.server.domain.export;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 새 원본 주소 목록과 그 주소들이 만료되는 때. 지워졌거나 이 가족 것이 아닌 사진은 빠진다. */
public record ExportPhotoUrlsResponse(Instant urlsExpireAt, List<PhotoUrl> urls) {

  public record PhotoUrl(UUID photoId, String url) {
  }
}
