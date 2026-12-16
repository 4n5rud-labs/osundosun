package com.osondoson.server.domain.steps.dto;

import java.time.LocalDate;
import java.util.List;

/** 이번 주 월요일부터 일요일까지. 아직 오지 않은 날은 0이다. */
public record StepsWeekResponse(int goal, List<Day> days) {

  public record Day(LocalDate day, long total, boolean reached) {
  }
}
