package com.osondoson.server.domain.calendar.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Table;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 일정의 미리 알림 설정 하나. 보낸 기록은 회차마다 event_reminder_sent 테이블에 따로 남긴다. */
@Entity
@Table(name = "event_reminder")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class EventReminder extends UuidEntity {

  @Column(nullable = false)
  private UUID eventId;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 12)
  private Reminder reminder;

  /** 미리 알림 한 줄. */
  public static EventReminder of(UUID eventId, Reminder reminder) {
    EventReminder eventReminder = new EventReminder();
    eventReminder.eventId = eventId;
    eventReminder.reminder = reminder;
    return eventReminder;
  }
}
