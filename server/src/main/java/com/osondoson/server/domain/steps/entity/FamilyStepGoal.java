package com.osondoson.server.domain.steps.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 가족 하루 목표 걸음. 가족마다 한 줄이고 구성원 누구나 바꾼다. */
@Entity
@Table(name = "family_step_goal")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class FamilyStepGoal {

  public static final int DEFAULT_GOAL = 40_000;

  @Id
  private UUID familyId;

  @Column(nullable = false)
  private int goal;

  @Column(nullable = false)
  private UUID updatedBy;

  @Column(nullable = false)
  private Instant updatedAt;

  /** 목표를 처음 정하는 가족의 빈 줄. */
  public static FamilyStepGoal of(UUID familyId) {
    FamilyStepGoal stepGoal = new FamilyStepGoal();
    stepGoal.familyId = familyId;
    return stepGoal;
  }

  /** 목표를 바꾸고 바꾼 사람을 남긴다. */
  public void change(int goal, UUID userId, Instant now) {
    this.goal = goal;
    this.updatedBy = userId;
    this.updatedAt = now;
  }
}
