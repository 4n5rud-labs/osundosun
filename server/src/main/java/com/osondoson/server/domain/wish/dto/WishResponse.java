package com.osondoson.server.domain.wish.dto;

import com.osondoson.server.domain.wish.entity.WishItem;
import java.time.Instant;
import java.util.UUID;

/** 위시 한 줄 응답. mine이 true면 앱이 고치기 버튼을 보인다. photoUrl은 미리 서명된 읽기 주소라 잠시 뒤 만료된다. */
public record WishResponse(
    UUID id,
    UUID ownerId,
    String title,
    Integer price,
    String link,
    String note,
    Instant createdAt,
    boolean mine,
    UUID photoMediaId,
    String photoUrl
) {

  /** 엔티티와 사진 주소로 응답을 만든다. 사진 주소는 여러 줄을 한 번에 서명하려고 서비스가 따로 구해 넘긴다. */
  public static WishResponse of(WishItem wish, UUID viewerId, String photoUrl) {
    return new WishResponse(
        wish.getId(),
        wish.getOwnerId(),
        wish.getTitle(),
        wish.getPriceKrw(),
        wish.getUrl(),
        wish.getNote(),
        wish.getCreatedAt(),
        wish.isOwnedBy(viewerId),
        wish.getMediaId(),
        photoUrl);
  }
}
