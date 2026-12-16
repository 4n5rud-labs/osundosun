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

/** 사진 댓글. 고치기는 없고 지우기만 있다. */
@Entity
@Table(name = "photo_comment")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class PhotoComment extends UuidEntity {

  public static final int BODY_MAX_LENGTH = 300;

  @Column(nullable = false)
  private UUID photoId;

  @Column(nullable = false)
  private UUID authorId;

  @Column(nullable = false, length = BODY_MAX_LENGTH)
  private String body;

  @Column(nullable = false)
  private Instant createdAt;

  /** 댓글 한 줄. */
  public static PhotoComment write(UUID photoId, UUID authorId, String body, Instant now) {
    PhotoComment comment = new PhotoComment();
    comment.photoId = photoId;
    comment.authorId = authorId;
    comment.body = body;
    comment.createdAt = now;
    return comment;
  }

  /** 쓴 사람인지. */
  public boolean isWrittenBy(UUID userId) {
    return authorId.equals(userId);
  }
}
