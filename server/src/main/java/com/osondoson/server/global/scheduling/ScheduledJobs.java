package com.osondoson.server.global.scheduling;

import com.osondoson.server.domain.anniversary.AnniversaryReminderJob;
import com.osondoson.server.domain.auth.RefreshTokenCleanupJob;
import com.osondoson.server.domain.calendar.EventReminderJob;
import com.osondoson.server.domain.dailypick.PickOpenJob;
import com.osondoson.server.domain.family.FamilyPurgeJob;
import com.osondoson.server.domain.media.PendingMediaCleanupJob;
import com.osondoson.server.domain.notification.NotificationCleanupJob;
import com.osondoson.server.domain.notification.push.PushDispatcher;
import java.time.Clock;
import java.time.Instant;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * 서버에서 저절로 도는 일을 모두 모은 시간표. @Scheduled는 이 파일에만 있다(요청 2026-11-04).
 *
 * <p>나눈 방법: 이 클래스는 "언제"만 정하고, "무엇을"은 각 도메인의 *Job 클래스가 한다.
 * Spring MVC에서 컨트롤러는 요청을 받아 서비스로 넘기기만 하는 것과 같은 관계다.
 * 로직을 여기로 옮기지 않은 이유: 가족이나 사진 코드를 고칠 때 그 정리 로직도 같은 도메인 폴더에 있어야 함께 고치기 쉽다.
 *
 * <p>시각은 여기서 한 번 읽어 runAt(now)으로 넘긴다. 테스트는 이 클래스를 거치지 않고 runAt에 원하는 시각을 넣는다.
 *
 * <p>새벽 정리 작업은 4시부터 10분 간격으로 띄워 한꺼번에 DB를 누르지 않게 했다. 새 정리 작업을 더할 때는 4시 30분 이후 빈 칸에 둔다
 * (4시 30분에는 deploy/backup-db.sh 백업이 돈다).
 */
@Component
@RequiredArgsConstructor
public class ScheduledJobs {

  private static final String SEOUL = "Asia/Seoul";

  private final PushDispatcher pushDispatcher;
  private final EventReminderJob eventReminderJob;
  private final PickOpenJob pickOpenJob;
  private final AnniversaryReminderJob anniversaryReminderJob;
  private final PendingMediaCleanupJob pendingMediaCleanupJob;
  private final RefreshTokenCleanupJob refreshTokenCleanupJob;
  private final NotificationCleanupJob notificationCleanupJob;
  private final FamilyPurgeJob familyPurgeJob;
  private final Clock clock;

  // 자주 도는 일

  /** 5초마다(push.dispatch-interval). 쌓인 알림을 푸시로 보낸다. 앞 실행이 끝난 뒤부터 세므로 겹쳐 돌지 않는다. */
  @Scheduled(fixedDelayString = "${push.dispatch-interval:PT5S}")
  public void dispatchPush() {
    pushDispatcher.dispatch();
  }

  /** 1분마다. 정각 미리 알림이 1분 안에 가도록. */
  @Scheduled(cron = "0 * * * * *")
  public void remindEvents() {
    eventReminderJob.runAt(now());
  }

  /** 매시 정각. 가족마다 시간대가 달라 "아침 9시"가 오는 때가 다르므로 한 시간마다 모든 가족을 본다. */
  @Scheduled(cron = "0 0 * * * *")
  public void openDailyPick() {
    pickOpenJob.runAt(now());
  }

  /** 매시 정각. 기념일 당일과 일주일 전 알림. 오늘의 질문과 같은 이유로 한 시간마다. */
  @Scheduled(cron = "0 0 * * * *")
  public void remindAnniversaries() {
    anniversaryReminderJob.runAt(now());
  }

  /** 매시 30분. 올리다 만 파일(하루 넘게 PENDING)을 지운다. */
  @Scheduled(cron = "0 30 * * * *")
  public void cleanPendingMedia() {
    pendingMediaCleanupJob.runAt(now());
  }

  // 새벽 정리 작업(한국 시간)

  /** 새벽 4시. 만료된 지 7일 지난 리프레시 토큰. */
  @Scheduled(cron = "0 0 4 * * *", zone = SEOUL)
  public void cleanRefreshTokens() {
    refreshTokenCleanupJob.runAt(now());
  }

  /** 새벽 4시 10분. 90일 지난 알림. */
  @Scheduled(cron = "0 10 4 * * *", zone = SEOUL)
  public void cleanNotifications() {
    notificationCleanupJob.runAt(now());
  }

  /** 새벽 4시 20분. 마지막 사람이 나간 지 30일 지난 가족을 사진 파일까지 지운다. */
  @Scheduled(cron = "0 20 4 * * *", zone = SEOUL)
  public void purgeEmptyFamilies() {
    familyPurgeJob.runAt(now());
  }

  private Instant now() {
    return Instant.now(clock);
  }
}
