package com.osondoson.server.domain.export;

import com.osondoson.server.domain.memo.dto.MemoResponse;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * 사진과 메모 전체 내려받기. 앱은 photos의 url(urlsExpireAt까지 유효)을 차례로 받아 fileName으로 저장하고,
 * memos는 글 파일 하나로 묶는다. 메모는 내가 볼 수 있는 것만 들어 있다.
 */
public record FamilyExportResponse(
    String familyName,
    Instant exportedAt,
    Instant urlsExpireAt,
    List<PhotoItem> photos,
    List<MemoResponse> memos
) {

  public record PhotoItem(
      UUID id,
      String url,
      String fileName,
      Instant takenAt,
      String caption,
      String place,
      String folderName,
      UUID uploaderId
  ) {
  }
}
