package com.osondoson.server.domain.album.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 가족 앨범 사진 한 장. 파일은 media_object에 있고 여기는 mediaId만 든다. */
@Entity
@Table(name = "photo")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Photo extends UuidEntity {

  public static final int CAPTION_MAX_LENGTH = 200;
  public static final int PLACE_MAX_LENGTH = 60;

  @Column(nullable = false)
  private UUID familyId;

  @Column(nullable = false)
  private UUID uploaderId;

  @Column(nullable = false)
  private UUID mediaId;

  private UUID folderId;

  /** 찍은 때. 앱이 사진 정보(EXIF)에서 읽어 보내고, 없으면 올린 때로 둔다. 앨범은 이 순서로 보인다. */
  @Column(nullable = false)
  private Instant takenAt;

  @Column(length = CAPTION_MAX_LENGTH)
  private String caption;

  @Column(length = PLACE_MAX_LENGTH)
  private String place;

  @Column(nullable = false)
  private Instant createdAt;

  /** 새 앨범 사진. AlbumService.createPhotos가 만든다. */
  public static Photo upload(
      UUID familyId, UUID uploaderId, UUID mediaId, UUID folderId,
      Instant takenAt, String caption, String place, Instant now) {
    Photo photo = new Photo();
    photo.familyId = familyId;
    photo.uploaderId = uploaderId;
    photo.mediaId = mediaId;
    photo.folderId = folderId;
    photo.takenAt = takenAt;
    photo.caption = caption;
    photo.place = place;
    photo.createdAt = now;
    return photo;
  }

  /** 찍은 때, 한마디, 장소를 바꾼다. */
  public void update(Instant takenAt, String caption, String place) {
    this.takenAt = takenAt;
    this.caption = caption;
    this.place = place;
  }

  /** 올린 사람인지. 고치기와 지우기 권한과 응답의 mine에 쓴다. */
  public boolean isUploadedBy(UUID userId) {
    return uploaderId.equals(userId);
  }
}
