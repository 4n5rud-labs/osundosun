package com.osondoson.server.domain.bucket.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 버킷 상세의 한마디. 고치기는 없고 지우기만 있다. */
@Entity
@Table(name = "bucket_comment")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class BucketComment extends UuidEntity {

  public static final int BODY_MAX_LENGTH = 300;

  @Column(nullable = false)
  private UUID bucketItemId;

  @Column(nullable = false)
  private UUID authorId;

  @Column(nullable = false, length = BODY_MAX_LENGTH)
  private String body;

  @Column(nullable = false)
  private Instant createdAt;

  /** 한마디 한 줄. */
  public static BucketComment write(UUID bucketItemId, UUID authorId, String body, Instant now) {
    BucketComment comment = new BucketComment();
    comment.bucketItemId = bucketItemId;
    comment.authorId = authorId;
    comment.body = body;
    comment.createdAt = now;
    return comment;
  }

  /** 쓴 사람인지. 지우기 권한과 응답의 mine에 쓴다. */
  public boolean isWrittenBy(UUID userId) {
    return authorId.equals(userId);
  }
}
