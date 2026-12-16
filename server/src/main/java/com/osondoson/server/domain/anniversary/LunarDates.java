package com.osondoson.server.domain.anniversary;

import com.ibm.icu.util.Calendar;
import com.ibm.icu.util.DangiCalendar;
import com.ibm.icu.util.TimeZone;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;

/**
 * 한국 음력 날짜를 그해 양력 날짜로 바꾼다. ICU의 DangiCalendar(동경 135도 기준)를 쓴다.
 * 윤달은 다루지 않는다(기념일은 평달로 지낸다). 그해 그 달이 29일까지면 30일은 29일로 지낸다.
 */
final class LunarDates {

  private static final String ZONE = "Asia/Seoul";

  private LunarDates() {
  }

  /** 음력 year년 month월 day일의 양력 날짜. year는 음력 해(대략 양력 해와 같다)다. */
  static LocalDate toSolar(int year, int month, int day) {
    DangiCalendar calendar = new DangiCalendar();
    calendar.setTimeZone(TimeZone.getTimeZone(ZONE));
    calendar.clear();
    // DangiCalendar의 EXTENDED_YEAR는 양력 해와 같은 숫자를 쓴다(설날이 그해 양력 1월이나 2월에 온다).
    calendar.set(Calendar.EXTENDED_YEAR, year);
    calendar.set(Calendar.MONTH, month - 1);
    calendar.set(Calendar.IS_LEAP_MONTH, 0);
    calendar.set(Calendar.DAY_OF_MONTH, 1);
    int lastDay = calendar.getActualMaximum(Calendar.DAY_OF_MONTH);
    calendar.set(Calendar.DAY_OF_MONTH, Math.min(day, lastDay));
    return LocalDate.ofInstant(Instant.ofEpochMilli(calendar.getTimeInMillis()), ZoneId.of(ZONE));
  }
}
