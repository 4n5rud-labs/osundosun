package com.osondoson.server.domain.calendar.entity;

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

/**
 * 가족 일정. 반복 일정도 한 줄이고, 조회할 때 가족 시간대로 펼친다.
 * 하루 종일 일정은 그날 가족 시간대 자정을 startAt으로 둔다.
 */
@Entity
@Table(name = "calendar_event")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class CalendarEvent extends UuidEntity {

  public static final int TITLE_MAX_LENGTH = 40;
  public static final int LOCATION_MAX_LENGTH = 60;

  @Column(nullable = false)
  private UUID familyId;

  @Column(nullable = false, length = TITLE_MAX_LENGTH)
  private String title;

  @Column(nullable = false)
  private Instant startAt;

  private Instant endAt;

  @Column(nullable = false)
  private boolean allDay;

  @Column(length = LOCATION_MAX_LENGTH)
  private String location;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 10)
  private RepeatRule repeatRule;

  @Column(nullable = false)
  private UUID createdBy;

  @Column(nullable = false)
  private UUID updatedBy;

  @Column(nullable = false)
  private Instant createdAt;

  @Column(nullable = false)
  private Instant updatedAt;

  /** 빈 일정. 내용은 CalendarService.apply가 update로 채운다(만들기와 고치기가 같은 검증을 거치게). */
  public static CalendarEvent create(UUID familyId, UUID userId, Instant now) {
    CalendarEvent event = new CalendarEvent();
    event.familyId = familyId;
    event.createdBy = userId;
    event.createdAt = now;
    return event;
  }

  /** 일정 내용을 바꾸고 고친 사람을 남긴다. */
  public void update(
      String title,
      Instant startAt,
      Instant endAt,
      boolean allDay,
      String location,
      RepeatRule repeatRule,
      UUID userId,
      Instant now) {
    this.title = title;
    this.startAt = startAt;
    this.endAt = endAt;
    this.allDay = allDay;
    this.location = location;
    this.repeatRule = repeatRule;
    this.updatedBy = userId;
    this.updatedAt = now;
  }
}
