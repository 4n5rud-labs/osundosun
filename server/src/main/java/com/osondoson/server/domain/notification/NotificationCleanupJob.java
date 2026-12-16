package com.osondoson.server.domain.notification;

import com.osondoson.server.domain.notification.repository.NotificationRepository;
import java.time.Duration;
import java.time.Instant;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/** 알림함은 90일까지만 남긴다. */
@Component
@RequiredArgsConstructor
public class NotificationCleanupJob {

  static final Duration KEEP = Duration.ofDays(90);

  private final NotificationRepository notificationRepository;

  /** ScheduledJobs가 매일 새벽 4시 10분(서울)에 부른다. 90일 지난 알림을 지운다. 알림함이 끝없이 쌓여 디스크(홈서버 500GB, GCP 무료 30GB)를 먹지 않게 한다. */
  @Transactional
  public void runAt(Instant now) {
    notificationRepository.deleteOlderThan(now.minus(KEEP));
  }
}
