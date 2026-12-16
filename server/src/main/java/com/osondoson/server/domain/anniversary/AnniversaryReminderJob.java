package com.osondoson.server.domain.anniversary;

import com.osondoson.server.domain.anniversary.entity.Anniversary;
import com.osondoson.server.domain.anniversary.entity.AnniversaryPreference;
import com.osondoson.server.domain.anniversary.repository.AnniversaryPreferenceRepository;
import com.osondoson.server.domain.anniversary.repository.AnniversaryRepository;
import com.osondoson.server.domain.family.FamilyAccess;
import com.osondoson.server.domain.family.entity.Family;
import com.osondoson.server.domain.family.repository.FamilyRepository;
import com.osondoson.server.domain.notification.KoreanParticle;
import com.osondoson.server.domain.notification.Notifier;
import com.osondoson.server.domain.notification.entity.NotificationKind;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * 기념일 알림. 가족 시간대 아침 9시 뒤에 하루 한 번, 당일에는 가족 모두에게,
 * 일주일 전에는 "일주일 전에 알려 주기"를 켠 사람에게 보낸다.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class AnniversaryReminderJob {

  static final int SEND_HOUR = 9;
  static final int WEEK = 7;

  private final FamilyRepository familyRepository;
  private final AnniversaryRepository anniversaryRepository;
  private final AnniversaryPreferenceRepository anniversaryPreferenceRepository;
  private final AnniversaryService anniversaryService;
  private final FamilyAccess familyAccess;
  private final Notifier notifier;
  private final TransactionTemplate transactionTemplate;

  /**
   * 가족마다 따로 트랜잭션을 연다. 한 가족에서 실패해도(예: 깨진 음력 데이터) 다른 가족 알림은 나가게 하려는 것이다.
   * 가족 시간대로 9시가 지난 가족만 처리하고, 오늘 이미 보냈는지는 remind 안의 claimDaily가 막는다.
   */
  public void runAt(Instant now) {
    for (Family family : familyRepository.findAllByDeletedAtIsNull()) {
      ZonedDateTime local = now.atZone(ZoneId.of(family.getTimezone()));
      if (local.getHour() < SEND_HOUR) {
        continue;
      }
      try {
        transactionTemplate.executeWithoutResult(status -> remind(family.getId(), local.toLocalDate()));
      } catch (RuntimeException exception) {
        log.warn("기념일 알림을 보내지 못했습니다. familyId={}", family.getId(), exception);
      }
    }
  }

  /**
   * 한 가족의 오늘 기념일 알림. claimDaily로 "오늘 기념일 알림을 보냈다"를 먼저 차지해 하루 한 번만 보낸다.
   * 당일은 가족 모두에게, 일주일 전은 그 설정을 켠 사람에게만 보낸다.
   */
  private void remind(UUID familyId, LocalDate today) {
    if (!notifier.claimDaily(familyId, NotificationKind.ANNIVERSARY, today)) {
      return;
    }
    List<Anniversary> anniversaries = anniversaryRepository.findAllByFamilyId(familyId);
    if (anniversaries.isEmpty()) {
      return;
    }
    LocalDate weekLater = today.plusDays(WEEK);
    for (Anniversary anniversary : anniversaries) {
      LocalDate next = anniversaryService.nextDate(anniversary, today);
      if (next.equals(today)) {
        notifier.toAll(familyId, new Notifier.Notice(
            NotificationKind.ANNIVERSARY, null, anniversary.getId().toString(),
            "오늘은 " + KoreanParticle.copula(anniversary.getTitle()), null));
      } else if (next.equals(weekLater)) {
        notifier.toMembers(familyId, weekBeforeRecipients(familyId), new Notifier.Notice(
            NotificationKind.ANNIVERSARY, null, anniversary.getId().toString(),
            KoreanParticle.subject(anniversary.getTitle()) + " 일주일 남았어요", null));
      }
    }
  }

  /** 일주일 전 알림을 받을 사람. 설정 줄이 없으면 켜진 것으로 친다(기본값이 켜짐). */
  private List<UUID> weekBeforeRecipients(UUID familyId) {
    // 설정을 한 번에 읽어 메모리에서 거른다. 구성원마다 읽으면 22명 가족에 22번 쿼리가 나간다.
    Map<UUID, Boolean> remindWeekBefore = anniversaryPreferenceRepository.findAllByFamilyId(familyId)
        .stream()
        .collect(Collectors.toMap(AnniversaryPreference::getUserId, AnniversaryPreference::isRemindWeekBefore));
    return familyAccess.activeMemberIds(familyId)
        .stream()
        .filter(memberId -> remindWeekBefore.getOrDefault(memberId, true))
        .toList();
  }
}
