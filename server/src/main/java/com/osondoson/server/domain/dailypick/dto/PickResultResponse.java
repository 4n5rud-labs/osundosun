package com.osondoson.server.domain.dailypick.dto;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * votes는 표가 많은 순서이고, 같으면 먼저 표를 받은 사람이 앞이다. 첫 줄이 그날의 한 명이다.
 * winnerMonthCount는 그 사람이 그달 1일부터 이날까지 뽑힌 횟수다.
 */
public record PickResultResponse(
    LocalDate date,
    String question,
    List<Vote> votes,
    List<Reason> reasons,
    int totalCount,
    int winnerMonthCount
) {

  public record Vote(UUID memberId, List<UUID> voterIds) {
  }

  public record Reason(UUID voterId, String text) {
  }
}
