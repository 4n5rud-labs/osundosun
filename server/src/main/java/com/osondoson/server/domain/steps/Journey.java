package com.osondoson.server.domain.steps;

import java.util.List;

/**
 * 가족이 모은 걸음으로 걷는 길. 도시 사이 거리(km)를 차례로 걷고, 끝까지 가면 처음부터 다시 돈다.
 * 한 걸음은 0.7m로 친다.
 */
final class Journey {

  static final double KM_PER_STEP = 0.0007;

  private record Leg(String from, String to, double km) {
  }

  private static final List<Leg> LEGS = List.of(
      new Leg("서울", "대전", 140),
      new Leg("대전", "대구", 150),
      new Leg("대구", "부산", 100),
      new Leg("부산", "광주", 260),
      new Leg("광주", "전주", 110),
      new Leg("전주", "서울", 210));

  private static final double LOOP_KM = LEGS.stream().mapToDouble(Leg::km).sum();

  /** 지금 걷는 구간의 출발 도시, 도착 도시, 0부터 1까지의 진행률. */
  record Position(String from, String to, double ratio) {
  }

  private Journey() {
  }

  /**
   * 누적 걸음으로 지금 어느 구간의 몇 퍼센트에 있는지 돌려준다. 한 바퀴(970km)를 넘으면 나머지로 다시 돈다.
   * 반복문 끝의 return은 부동소수 오차로 km가 한 바퀴와 같아진 경우를 위한 것이다.
   */
  static Position at(long totalSteps) {
    double km = (totalSteps * KM_PER_STEP) % LOOP_KM;
    for (Leg leg : LEGS) {
      if (km < leg.km()) {
        return new Position(leg.from(), leg.to(), km / leg.km());
      }
      km -= leg.km();
    }
    Leg last = LEGS.getLast();
    return new Position(last.from(), last.to(), 1.0);
  }
}
