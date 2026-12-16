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

/**
 * 가족 투표. 마감 시각이 지나면 따로 작업을 돌리지 않아도 읽을 때 끝난 투표로 본다.
 * closedAt은 만든 사람이 직접 끝낸 시각이다.
 */
@Entity
@Table(name = "poll")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Poll extends UuidEntity {

  public static final int QUESTION_MAX_LENGTH = 60;

  @Column(nullable = false)
  private UUID familyId;

  @Column(nullable = false)
  private UUID createdBy;

  @Column(nullable = false, length = QUESTION_MAX_LENGTH)
  private String question;

  @Column(nullable = false)
  private boolean multiSelect;

  @Column(nullable = false)
  private boolean membersCanAdd;

  /** 비어 있으면 만든 사람이 끝낼 때까지 받는다. */
  private Instant closesAt;

  private Instant closedAt;

  /** 끝난 뒤 만든 사람이 정한 결과. 정하지 않았으면 비어 있다. */
  private UUID decidedOptionId;

  @Column(nullable = false)
  private Instant createdAt;

  /** 새 투표. closesAt이 null이면 마감 없이 받는다. */
  public static Poll create(
      UUID familyId,
      UUID createdBy,
      String question,
      boolean multiSelect,
      boolean membersCanAdd,
      Instant closesAt,
      Instant now) {
    Poll poll = new Poll();
    poll.familyId = familyId;
    poll.createdBy = createdBy;
    poll.question = question;
    poll.multiSelect = multiSelect;
    poll.membersCanAdd = membersCanAdd;
    poll.closesAt = closesAt;
    poll.createdAt = now;
    return poll;
  }

  /** 직접 끝낸다. 이미 끝냈으면 처음 끝낸 시각을 그대로 둔다(끝난 순 정렬이 흔들리지 않게). */
  public void close(Instant now) {
    if (closedAt == null) {
      this.closedAt = now;
    }
  }

  /** 아직 받는 중이었으면 지금 끝내고 결과를 정한다. */
  public void decide(UUID optionId, Instant now) {
    close(now);
    this.decidedOptionId = optionId;
  }

  /** 끝났는지. 마감 시각이 지나면 closedAt이 비어 있어도 끝난 것으로 본다. 마감마다 스케줄러를 돌리지 않으려고 읽는 순간 계산한다. */
  public boolean isClosed(Instant now) {
    return endedAt(now) != null;
  }

  /** 직접 끝낸 시각, 아니면 지나간 마감 시각. 아직 받는 중이면 null. */
  public Instant endedAt(Instant now) {
    if (closedAt != null) {
      return closedAt;
    }
    if (closesAt != null && !now.isBefore(closesAt)) {
      return closesAt;
    }
    return null;
  }

  /** 만든 사람인지. 끝내기, 결과 정하기, 지우기 권한 확인에 쓴다. */
  public boolean isCreatedBy(UUID userId) {
    return createdBy.equals(userId);
  }
}
