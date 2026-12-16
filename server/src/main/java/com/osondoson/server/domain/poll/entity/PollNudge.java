package com.osondoson.server.domain.poll.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.time.Duration;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** "아직 안 한 가족에게 알리기" 한 건. 같은 사람에게 6시간 안에 다시 보내지 않으려고 기록한다. 실제 푸시는 Notifier가 보낸다. */
@Entity
@Table(name = "poll_nudge")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class PollNudge extends UuidEntity {

  /** 같은 사람에게 이 간격 안에는 다시 보내지 않는다. */
  public static final Duration COOLDOWN = Duration.ofHours(6);

  @Column(nullable = false)
  private UUID pollId;

  @Column(nullable = false)
  private UUID fromUserId;

  @Column(nullable = false)
  private UUID toUserId;

  @Column(nullable = false)
  private Instant createdAt;

  /** 재촉 기록 한 줄. */
  public static PollNudge of(UUID pollId, UUID fromUserId, UUID toUserId, Instant now) {
    PollNudge nudge = new PollNudge();
    nudge.pollId = pollId;
    nudge.fromUserId = fromUserId;
    nudge.toUserId = toUserId;
    nudge.createdAt = now;
    return nudge;
  }
}
