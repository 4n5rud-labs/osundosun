package com.osondoson.server.domain.calendar.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 폰에 있는 캘린더 하나. deviceCalendarId는 폰의 캘린더 id라 사람마다 겹칠 수 있다. */
@Entity
@Table(name = "linked_calendar")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class LinkedCalendar extends UuidEntity {

  @Column(nullable = false)
  private UUID userId;

  @Column(nullable = false, length = 200)
  private String deviceCalendarId;

  @Column(nullable = false, length = 60)
  private String name;

  @Column(nullable = false, length = 30)
  private String source;

  @Column(nullable = false)
  private boolean shared;

  /** 처음 보는 폰 캘린더의 연결 줄. */
  public static LinkedCalendar of(UUID userId, String deviceCalendarId) {
    LinkedCalendar calendar = new LinkedCalendar();
    calendar.userId = userId;
    calendar.deviceCalendarId = deviceCalendarId;
    return calendar;
  }

  /** 이름, 출처(구글, 삼성 등), 나눌지를 바꾼다. */
  public void update(String name, String source, boolean shared) {
    this.name = name;
    this.source = source;
    this.shared = shared;
  }
}
