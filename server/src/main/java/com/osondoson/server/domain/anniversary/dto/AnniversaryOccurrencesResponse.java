package com.osondoson.server.domain.anniversary.dto;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/** 캘린더 한 달에 그릴 기념일. 같은 기념일은 한 달에 한 번만 온다. */
public record AnniversaryOccurrencesResponse(List<Item> occurrences) {

  public record Item(UUID anniversaryId, String title, LocalDate date, UUID wishOwnerId) {
  }
}
