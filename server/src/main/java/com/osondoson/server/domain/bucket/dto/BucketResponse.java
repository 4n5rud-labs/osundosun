package com.osondoson.server.domain.bucket.dto;

import com.osondoson.server.domain.album.dto.PhotoThumb;
import com.osondoson.server.domain.bucket.entity.BucketWhen;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * 사람은 id만 내려준다. 이름과 호칭, 캐릭터 색은 앱이 가족 조회 결과에서 찾아 붙인다.
 * withIds가 비어 있으면 다 같이다.
 */
public record BucketResponse(
    UUID id,
    String title,
    UUID proposerId,
    Instant proposedAt,
    List<UUID> withIds,
    BucketWhen when,
    String whenNote,
    List<UUID> meTooIds,
    boolean meToo,
    List<CommentResponse> comments,
    boolean done,
    LocalDate doneOn,
    String doneNote,
    UUID doneById,
    List<PhotoThumb> donePhotos
) {

  /** 한마디 한 줄. mine이 true면 앱이 지우기 링크를 보인다. */
  public record CommentResponse(UUID id, UUID authorId, String body, Instant createdAt, boolean mine) {
  }
}
