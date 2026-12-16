package com.osondoson.server.domain.steps.dto;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * 순위는 없고 가족 합계로 목표를 채운다. members에는 걸음을 나누는 사람만 들어간다.
 * journey는 지금까지 모은 걸음으로 걸은 길이다.
 */
public record StepsTodayResponse(
    LocalDate day,
    int goal,
    long total,
    List<Member> members,
    Journey journey
) {

  public record Member(UUID userId, int steps) {
  }

  public record Journey(String from, String to, double ratio) {
  }
}
