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

/** 하트로 누른 "나도". 넣기는 리포지토리의 ON CONFLICT 쿼리로만 해서, 두 번 눌러도 한 줄만 남는다. */
@Entity
@Table(name = "bucket_me_too")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class BucketMeToo extends UuidEntity {

  @Column(nullable = false)
  private UUID bucketItemId;

  @Column(nullable = false)
  private UUID userId;

  @Column(nullable = false)
  private Instant createdAt;
}
