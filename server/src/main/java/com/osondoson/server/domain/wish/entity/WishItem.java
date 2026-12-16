package com.osondoson.server.domain.wish.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * 위시리스트 한 줄. 가족마다 따로 두고(본가와 처가에 보여 줄 목록이 다를 수 있다), 올린 사람만 고친다.
 * 사진은 한 장까지, 파일은 media_object에 있고 여기는 mediaId만 든다.
 */
@Entity
@Table(name = "wish_item")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class WishItem extends UuidEntity {

  public static final int TITLE_MAX_LENGTH = 40;
  public static final int NOTE_MAX_LENGTH = 200;
  public static final int URL_MAX_LENGTH = 500;

  @Column(nullable = false)
  private UUID familyId;

  @Column(nullable = false)
  private UUID ownerId;

  @Column(nullable = false, length = TITLE_MAX_LENGTH)
  private String title;

  private Integer priceKrw;

  @Column(length = URL_MAX_LENGTH)
  private String url;

  @Column(length = NOTE_MAX_LENGTH)
  private String note;

  private UUID mediaId;

  @Column(nullable = false)
  private Instant createdAt;

  @Column(nullable = false)
  private Instant updatedAt;

  /** 새 위시. 칸 채우기는 update와 같은 규칙이라 update를 부른다. */
  public static WishItem create(
      UUID familyId, UUID ownerId, String title, Integer priceKrw, String url, String note, Instant now) {
    WishItem wish = new WishItem();
    wish.familyId = familyId;
    wish.ownerId = ownerId;
    wish.createdAt = now;
    wish.update(title, priceKrw, url, note, now);
    return wish;
  }

  /** 모든 칸을 바꾼다. 빈 값 정리(strip, blank를 null로)는 서비스에서 끝낸 뒤 넘어온다. */
  public void update(String title, Integer priceKrw, String url, String note, Instant now) {
    this.title = title;
    this.priceKrw = priceKrw;
    this.url = url;
    this.note = note;
    this.updatedAt = now;
  }

  /** 사진을 바꾸거나(null이면) 뺀다. 옛 파일 삭제는 서비스가 한다. */
  public void changePhoto(UUID mediaId) {
    this.mediaId = mediaId;
  }

  public boolean isOwnedBy(UUID userId) {
    return ownerId.equals(userId);
  }
}
