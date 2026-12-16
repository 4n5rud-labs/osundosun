package com.osondoson.server.domain.calendar.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 나누기로 한 폰 캘린더에서 앱이 올린 개인 일정. 반복은 앱이 펼쳐서 올린다. */
@Entity
@Table(name = "shared_event")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class SharedEvent extends UuidEntity {

  @Column(nullable = false)
  private UUID linkedCalendarId;

  @Column(nullable = false)
  private UUID userId;

  @Column(nullable = false, length = 200)
  private String externalId;

  @Column(nullable = false, length = 100)
  private String title;

  @Column(nullable = false)
  private Instant startAt;

  private Instant endAt;

  @Column(nullable = false)
  private boolean allDay;

  /** 앱이 올린 개인 일정 한 줄. */
  public static SharedEvent of(
      UUID linkedCalendarId,
      UUID userId,
      String externalId,
      String title,
      Instant startAt,
      Instant endAt,
      boolean allDay) {
    SharedEvent event = new SharedEvent();
    event.linkedCalendarId = linkedCalendarId;
    event.userId = userId;
    event.externalId = externalId;
    event.title = title;
    event.startAt = startAt;
    event.endAt = endAt;
    event.allDay = allDay;
    return event;
  }
}
