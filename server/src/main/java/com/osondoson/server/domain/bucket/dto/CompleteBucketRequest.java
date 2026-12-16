package com.osondoson.server.domain.bucket.dto;

import com.osondoson.server.domain.bucket.entity.BucketItem;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/** photoMediaIds는 사진 올리기로 받은 mediaId들이다. 사진은 앨범의 버킷리스트 폴더에도 들어간다. */
public record CompleteBucketRequest(
    @NotNull(message = "해낸 날을 골라 주세요.")
    LocalDate doneOn,
    @Size(max = BucketItem.DONE_NOTE_MAX_LENGTH, message = "300자 이하로 입력해 주세요.")
    String note,
    @Size(max = 10, message = "사진은 10장까지 올릴 수 있습니다.")
    List<UUID> photoMediaIds
) {

  /** 사진 없이 보낸 요청(null)도 빈 목록으로 다룬다. 서비스에서 null 검사를 반복하지 않으려는 것이다. */
  public List<UUID> photoMediaIdsOrEmpty() {
    if (photoMediaIds == null) {
      return List.of();
    }
    return photoMediaIds;
  }
}
