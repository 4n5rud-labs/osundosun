package com.osondoson.server.domain.poll.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 표 한 장. 여러 개 고르기면 한 사람이 여러 줄을 가진다. */
@Entity
@Table(name = "poll_vote")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class PollVote extends UuidEntity {

  @Column(nullable = false)
  private UUID pollId;

  @Column(nullable = false)
  private UUID optionId;

  @Column(nullable = false)
  private UUID userId;

  @Column(nullable = false)
  private Instant createdAt;

  /** 표 한 장. */
  public static PollVote of(UUID pollId, UUID optionId, UUID userId, Instant now) {
    PollVote vote = new PollVote();
    vote.pollId = pollId;
    vote.optionId = optionId;
    vote.userId = userId;
    vote.createdAt = now;
    return vote;
  }
}
