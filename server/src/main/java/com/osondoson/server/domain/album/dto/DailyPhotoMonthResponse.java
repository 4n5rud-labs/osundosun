package com.osondoson.server.domain.album.dto;

import java.time.LocalDate;
import java.time.YearMonth;
import java.util.List;
import java.util.UUID;

/** 오늘의 한 장 모음. days는 최근 날부터, 아무도 고르지 않은 날은 없다. */
public record DailyPhotoMonthResponse(YearMonth month, List<Day> days) {

  public record Day(LocalDate day, List<Pick> picks) {
  }

  public record Pick(UUID memberId, PhotoThumb photo) {
  }
}
