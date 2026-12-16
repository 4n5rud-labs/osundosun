package com.osondoson.server.domain.bucket.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 함께할 사람 한 명. 한 줄도 없으면 다 같이다. */
@Entity
@Table(name = "bucket_participant")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class BucketParticipant extends UuidEntity {

  @Column(nullable = false)
  private UUID bucketItemId;

  @Column(nullable = false)
  private UUID userId;

  /** 함께할 사람 한 줄. */
  public static BucketParticipant of(UUID bucketItemId, UUID userId) {
    BucketParticipant participant = new BucketParticipant();
    participant.bucketItemId = bucketItemId;
    participant.userId = userId;
    return participant;
  }
}
