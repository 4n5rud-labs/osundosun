package com.osondoson.server.domain.dailypick;

import com.osondoson.server.domain.family.entity.Family;
import com.osondoson.server.domain.family.repository.FamilyRepository;
import com.osondoson.server.domain.notification.Notifier;
import com.osondoson.server.domain.notification.entity.NotificationKind;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * 오늘의 질문 알림. 질문은 자정에 바뀌지만 알림은 가족 시간대 아침 9시에 보낸다.
 * 매시 정각에 돌고, 9시가 지났는데 그날 아직 안 보낸 가족에게만 보낸다(서버가 9시에 꺼져 있었어도 보낸다).
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class PickOpenJob {

  static final int SEND_HOUR = 9;

  private final FamilyRepository familyRepository;
  private final DailyPickService dailyPickService;
  private final Notifier notifier;
  private final TransactionTemplate transactionTemplate;

  /**
   * 9시가 지난 가족마다 오늘 질문을 열고 알림을 보낸다. 가족마다 따로 트랜잭션이라 한 가족이 실패해도 다른 가족은 나간다.
   * claimDaily를 먼저 부르는 이유: 매시 도는 스케줄러가 같은 날 두 번 보내지 않게 "오늘 보냈다"를 DB에 먼저 차지한다.
   */
  public void runAt(Instant now) {
    for (Family family : familyRepository.findAllByDeletedAtIsNull()) {
      ZonedDateTime local = now.atZone(ZoneId.of(family.getTimezone()));
      if (local.getHour() < SEND_HOUR) {
        continue;
      }
      LocalDate today = local.toLocalDate();
      try {
        transactionTemplate.executeWithoutResult(status -> {
          if (!notifier.claimDaily(family.getId(), NotificationKind.PICK_OPEN, today)) {
            return;
          }
          String question = dailyPickService.openToday(family.getId());
          notifier.toAll(family.getId(), new Notifier.Notice(
              NotificationKind.PICK_OPEN, null, today.toString(), "오늘의 질문이 도착했어요", question));
        });
      } catch (RuntimeException exception) {
        log.warn("오늘의 질문 알림을 보내지 못했습니다. familyId={}", family.getId(), exception);
      }
    }
  }
}
