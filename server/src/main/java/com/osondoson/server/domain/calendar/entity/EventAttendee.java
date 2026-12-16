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

/** 일정에 함께할 사람과 그 사람의 답. */
@Entity
@Table(name = "event_attendee")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class EventAttendee extends UuidEntity {

  @Column(nullable = false)
  private UUID eventId;

  @Column(nullable = false)
  private UUID userId;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 10)
  private AttendState state;

  /** 함께할 사람으로 넣는다. 답은 "모름"으로 시작한다. */
  public static EventAttendee invite(UUID eventId, UUID userId) {
    EventAttendee attendee = new EventAttendee();
    attendee.eventId = eventId;
    attendee.userId = userId;
    attendee.state = AttendState.UNKNOWN;
    return attendee;
  }

  /** 내 답을 바꾼다. */
  public void answer(AttendState state) {
    this.state = state;
  }
}
