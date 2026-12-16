package com.osondoson.server.domain.dailypick.dto;

import java.time.YearMonth;
import java.util.List;
import java.util.UUID;

/** 그달에 한 명이라도 고른 날만. 최근 날부터. */
public record PickHistoryResponse(
    YearMonth month,
    int days,
    List<MemberCount> countsByMember,
    List<Entry> entries
) {

  public record MemberCount(UUID memberId, int count) {
  }

  public record Entry(java.time.LocalDate date, String question, UUID winnerId, int votes) {
  }
}
