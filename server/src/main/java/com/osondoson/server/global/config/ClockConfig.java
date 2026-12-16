package com.osondoson.server.global.config;

import java.time.Clock;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * 시간을 Clock 빈 하나로 받는다.
 * 서비스와 스케줄러는 Instant.now()를 직접 부르지 않고 Instant.now(clock)을 쓴다. 테스트에서 MutableClock으로 바꿔 끼워
 * "마감이 지난 투표", "기념일 일주일 전 9시" 같은 시간 조건을 실제로 기다리지 않고 검증하기 위해서다.
 * UTC로 두는 이유: DB(timestamptz)와 응답(Instant)이 모두 UTC이고, 가족별 시간대는 Family.timeZone으로 따로 계산한다.
 */
@Configuration
public class ClockConfig {

  @Bean
  public Clock clock() {
    return Clock.systemUTC();
  }
}
