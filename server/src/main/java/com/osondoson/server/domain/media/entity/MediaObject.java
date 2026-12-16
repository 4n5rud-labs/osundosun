package com.osondoson.server.domain.media.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 저장소에 올린(또는 올릴) 파일 하나. 키는 families/{가족}/{id}.{확장자}라 가족 단위로 정리할 수 있다. */
@Entity
@Table(name = "media_object")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class MediaObject extends UuidEntity {

  @Column(nullable = false)
  private UUID familyId;

  @Column(nullable = false)
  private UUID ownerId;

  @Column(nullable = false, length = 200)
  private String objectKey;

  @Column(nullable = false, length = 40)
  private String contentType;

  @Column(nullable = false)
  private long sizeBytes;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 10)
  private MediaStatus status;

  @Column(nullable = false)
  private Instant createdAt;

  private Instant attachedAt;

  /** 앱이 함께 올린 작은 사진(목록용 JPEG). 없으면 원본을 쓴다. */
  private String thumbKey;

  /** 업로드 주소를 내줄 때 만드는 줄. 키를 id로 만들어서 앱이 보낸 파일 이름을 쓰지 않는다(이름 충돌과 경로 조작을 막는다). */
  public static MediaObject pending(
      UUID familyId, UUID ownerId, String extension, String contentType, long sizeBytes, Instant now) {
    MediaObject media = new MediaObject();
    media.familyId = familyId;
    media.ownerId = ownerId;
    media.objectKey = "families/" + familyId + "/" + media.getId() + "." + extension;
    media.contentType = contentType;
    media.sizeBytes = sizeBytes;
    media.status = MediaStatus.PENDING;
    media.createdAt = now;
    return media;
  }

  /** 앱이 작은 사진도 올리겠다고 했을 때 그 키를 정한다. */
  public void planThumbnail() {
    this.thumbKey = "families/" + familyId + "/" + getId() + "_thumb.jpg";
  }

  /** 작은 사진이 올라오지 않았으면 원본만 쓴다. */
  public void dropThumbnail() {
    this.thumbKey = null;
  }

  /** 작은 사진이 있는지. 없으면 목록에도 원본 주소를 쓴다. */
  public boolean hasThumbnail() {
    return thumbKey != null;
  }

  /** 어디엔가 붙었다. 이제 정리 스케줄러가 지우지 않는다. */
  public void attach(Instant now) {
    this.status = MediaStatus.READY;
    this.attachedAt = now;
  }

  /** 아직 붙지 않았는지. 같은 파일을 두 곳에 붙이는 것을 막을 때 쓴다. */
  public boolean isPending() {
    return status == MediaStatus.PENDING;
  }
}
