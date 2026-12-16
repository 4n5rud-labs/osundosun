package com.osondoson.server.domain.status.entity;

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

/** 상태에 보낸 하트나 빠른 답장 한 건. 어느 가족 화면에서 보냈는지 familyId로 남긴다. */
@Entity
@Table(name = "status_reaction")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class StatusReaction extends UuidEntity {

  public static final int BODY_MAX_LENGTH = 40;

  @Column(nullable = false)
  private UUID familyId;

  @Column(nullable = false)
  private UUID fromUserId;

  @Column(nullable = false)
  private UUID toUserId;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 10)
  private ReactionKind kind;

  @Column(length = BODY_MAX_LENGTH)
  private String body;

  @Column(nullable = false)
  private Instant createdAt;

  /** 하트 한 건. */
  public static StatusReaction heart(UUID familyId, UUID from, UUID to, Instant now) {
    return create(familyId, from, to, ReactionKind.HEART, null, now);
  }

  /** 답장 한 건. */
  public static StatusReaction reply(UUID familyId, UUID from, UUID to, String body, Instant now) {
    return create(familyId, from, to, ReactionKind.REPLY, body, now);
  }

  private static StatusReaction create(
      UUID familyId, UUID from, UUID to, ReactionKind kind, String body, Instant now) {
    StatusReaction reaction = new StatusReaction();
    reaction.familyId = familyId;
    reaction.fromUserId = from;
    reaction.toUserId = to;
    reaction.kind = kind;
    reaction.body = body;
    reaction.createdAt = now;
    return reaction;
  }
}
