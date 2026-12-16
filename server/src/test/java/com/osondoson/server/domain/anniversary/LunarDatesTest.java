package com.osondoson.server.domain.anniversary;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.LocalDate;
import org.junit.jupiter.api.Test;

/** 설날과 추석처럼 날짜가 알려진 음력 날로 맞는지 본다. */
class LunarDatesTest {

  @Test
  void knownHolidays() {
    assertThat(LunarDates.toSolar(2025, 1, 1)).isEqualTo(LocalDate.of(2025, 1, 29));
    assertThat(LunarDates.toSolar(2026, 1, 1)).isEqualTo(LocalDate.of(2026, 2, 17));
    assertThat(LunarDates.toSolar(2026, 8, 15)).isEqualTo(LocalDate.of(2026, 9, 25));
    assertThat(LunarDates.toSolar(2027, 1, 1)).isEqualTo(LocalDate.of(2027, 2, 7));
  }

  @Test
  void thirtiethFallsBackToLastDayOfShortMonth() {
    // 2026년 음력 2월은 29일까지다.
    assertThat(LunarDates.toSolar(2026, 2, 30)).isEqualTo(LunarDates.toSolar(2026, 2, 29));
  }
}
