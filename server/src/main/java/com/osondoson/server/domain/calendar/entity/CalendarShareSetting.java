package com.osondoson.server.domain.calendar.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 사람마다 하나인 개인 일정 공개 범위. PK가 userId라 UuidEntity를 쓰지 않는다. */
@Entity
@Table(name = "calendar_share_setting")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class CalendarShareSetting {

  @Id
  private UUID userId;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 10)
  private ShareVisibility visibility;

  @Column(nullable = false)
  private Instant updatedAt;

  /** 처음 설정하는 사람의 줄. 기본은 제목까지 보이기. */
  public static CalendarShareSetting of(UUID userId) {
    CalendarShareSetting setting = new CalendarShareSetting();
    setting.userId = userId;
    setting.visibility = ShareVisibility.TITLES;
    return setting;
  }

  /** 공개 범위를 바꾼다. */
  public void change(ShareVisibility visibility, Instant now) {
    this.visibility = visibility;
    this.updatedAt = now;
  }
}
