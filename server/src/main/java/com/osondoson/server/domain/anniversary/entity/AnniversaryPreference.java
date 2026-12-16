package com.osondoson.server.domain.anniversary.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 가족마다 내 기념일 알림 설정. 지금은 일주일 전 알림 하나뿐이다. */
@Entity
@Table(name = "anniversary_preference")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class AnniversaryPreference extends UuidEntity {

  @Column(nullable = false)
  private UUID familyId;

  @Column(nullable = false)
  private UUID userId;

  @Column(nullable = false)
  private boolean remindWeekBefore;

  /** 기본 설정. 일주일 전 알림을 켠 상태로 시작한다(선물 준비할 시간을 주려는 기능이라). */
  public static AnniversaryPreference defaults(UUID familyId, UUID userId) {
    AnniversaryPreference preference = new AnniversaryPreference();
    preference.familyId = familyId;
    preference.userId = userId;
    preference.remindWeekBefore = true;
    return preference;
  }

  /** 일주일 전 알림을 켜거나 끈다. */
  public void change(boolean remindWeekBefore) {
    this.remindWeekBefore = remindWeekBefore;
  }
}
