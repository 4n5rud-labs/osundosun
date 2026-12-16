package com.osondoson.server.domain.steps.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 가족마다 내 걸음을 나눌지와 걸음 알림. 줄이 없으면 defaults()의 값으로 본다. */
@Entity
@Table(name = "step_preference")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class StepPreference extends UuidEntity {

  @Column(nullable = false)
  private UUID familyId;

  @Column(nullable = false)
  private UUID userId;

  @Column(nullable = false)
  private boolean shareSteps;

  @Column(nullable = false)
  private boolean notifyGoal;

  @Column(nullable = false)
  private boolean eveningSummary;

  /** 기본 설정. 처음 쓰는 사람도 바로 가족 합계에 들어가도록 나누기를 켠 상태로 시작한다. */
  public static StepPreference defaults(UUID familyId, UUID userId) {
    StepPreference preference = new StepPreference();
    preference.familyId = familyId;
    preference.userId = userId;
    preference.shareSteps = true;
    preference.notifyGoal = true;
    preference.eveningSummary = false;
    return preference;
  }

  /** 세 설정을 통째로 바꾼다. */
  public void change(boolean shareSteps, boolean notifyGoal, boolean eveningSummary) {
    this.shareSteps = shareSteps;
    this.notifyGoal = notifyGoal;
    this.eveningSummary = eveningSummary;
  }
}
