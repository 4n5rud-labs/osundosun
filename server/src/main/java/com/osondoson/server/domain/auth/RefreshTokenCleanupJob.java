package com.osondoson.server.domain.auth;

import com.osondoson.server.domain.auth.repository.RefreshTokenRepository;
import java.time.Duration;
import java.time.Instant;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/**
 * 만료된 지 7일이 넘은 리프레시 토큰을 매일 지운다.
 * 바로 지우지 않는 이유: 만료 직후 들어온 요청을 로그로 추적할 여유를 남기기 위해서다.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class RefreshTokenCleanupJob {

  private static final Duration RETENTION_AFTER_EXPIRY = Duration.ofDays(7);

  private final RefreshTokenRepository refreshTokenRepository;

  /** ScheduledJobs가 매일 새벽 4시(한국 시간)에 부른다. 사용자가 적은 시간이라 대량 삭제가 다른 요청과 덜 부딪친다. */
  @Transactional
  public void runAt(Instant now) {
    Instant threshold = now.minus(RETENTION_AFTER_EXPIRY);
    int deletedCount = refreshTokenRepository.deleteExpiredBefore(threshold);
    log.info("Deleted {} refresh tokens expired before {}", deletedCount, threshold);
  }
}
