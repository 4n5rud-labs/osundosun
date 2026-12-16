package com.osondoson.server.domain.notification;

import com.osondoson.server.domain.family.FamilyAccess;
import com.osondoson.server.domain.family.FamilyService;
import com.osondoson.server.domain.family.entity.MemberNickname;
import com.osondoson.server.domain.family.repository.MemberNicknameRepository;
import com.osondoson.server.domain.notification.entity.Notification;
import com.osondoson.server.domain.notification.entity.NotificationKind;
import com.osondoson.server.domain.notification.entity.NotificationSetting;
import com.osondoson.server.domain.notification.repository.NotificationDailyRunRepository;
import com.osondoson.server.domain.notification.repository.NotificationRepository;
import com.osondoson.server.domain.notification.repository.NotificationSettingRepository;
import com.osondoson.server.domain.user.entity.AppUser;
import com.osondoson.server.domain.user.repository.AppUserRepository;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/**
 * 다른 도메인이 알림을 남길 때 부르는 곳. 부르는 쪽 트랜잭션 안에서 알림 줄만 쓰고,
 * 푸시는 커밋된 뒤 PushDispatcher가 보낸다(트랜잭셔널 아웃박스).
 *
 * <p>글에 {actor}를 쓰면 받는 사람이 그 사람을 부르는 호칭(없으면 본명)과 조사 "이/가"로 바뀐다.
 * 예: "{actor} 상태를 바꿨어요"는 자식에게 "엄마가 상태를 바꿨어요", 남편에게 "여보가 상태를 바꿨어요"가 된다.
 */
@Component
@RequiredArgsConstructor
public class Notifier {

  static final String ACTOR = "{actor}";

  /** 이 시간 안에 같은 사람이 상태를 또 바꾸면 알림 한 줄로 합치고 푸시는 한 번만 보낸다. */
  static final Duration MERGE_WINDOW = Duration.ofMinutes(10);

  private final NotificationRepository notificationRepository;
  private final NotificationDailyRunRepository notificationDailyRunRepository;
  private final NotificationSettingRepository notificationSettingRepository;
  private final MemberNicknameRepository memberNicknameRepository;
  private final AppUserRepository appUserRepository;
  private final FamilyAccess familyAccess;
  private final FamilyService familyService;
  private final Clock clock;

  /** actorId는 비워도 된다(오늘의 질문, 기념일처럼 사람이 만든 알림이 아닐 때). */
  public record Notice(NotificationKind kind, UUID actorId, String targetId, String title, String detail) {
  }

  /** 나(actor)를 뺀 가족 모두에게. 대부분의 도메인(상태, 사진, 일정 등)이 이것을 부른다. */
  @Transactional
  public void toOthers(UUID familyId, Notice notice) {
    List<UUID> recipients = familyAccess.activeMemberIds(familyId)
        .stream()
        .filter(memberId -> !memberId.equals(notice.actorId()))
        .toList();
    toMembers(familyId, recipients, notice);
  }

  /** 가족 모두에게. 오늘의 질문 열림, 기념일처럼 보낸 사람이 없는 알림에 쓴다. */
  @Transactional
  public void toAll(UUID familyId, Notice notice) {
    toMembers(familyId, familyAccess.activeMemberIds(familyId), notice);
  }

  /**
   * 고른 사람들에게(예: 일정에 같이 가는 사람, 댓글 받은 사진 주인). 지금 구성원이 아닌 사람은 빠진다.
   * 받는 사람마다 줄 하나를 쓰고, 푸시를 보낼지는 여기서 정해 둔다(설정 꺼짐, 조용한 시간이면 SKIPPED). 보내는 일 자체는 PushDispatcher가 커밋 뒤에 한다.
   * 여기서 바로 FCM을 부르지 않는 이유: 부르는 쪽 트랜잭션이 롤백돼도 푸시는 이미 나가 버리고, FCM이 느리면 API 응답도 같이 느려진다.
   */
  @Transactional
  public void toMembers(UUID familyId, Collection<UUID> recipientIds, Notice notice) {
    List<UUID> members = familyAccess.activeMemberIds(familyId);
    List<UUID> recipients = recipientIds.stream().distinct().filter(members::contains).toList();
    if (recipients.isEmpty()) {
      return;
    }
    Instant now = Instant.now(clock);
    int hour = now.atZone(ZoneId.of(familyService.findFamily(familyId).getTimezone())).getHour();
    Map<UUID, NotificationSetting> settings = notificationSettingRepository.findAllById(recipients)
        .stream()
        .collect(Collectors.toMap(NotificationSetting::getUserId, Function.identity()));
    Function<UUID, String> titleFor = titleFor(familyId, notice);
    Set<UUID> alreadyPushed = mergeRecent(familyId, notice, now);
    List<Notification> notifications = recipients.stream()
        .map(recipientId -> {
          NotificationSetting setting = settings.getOrDefault(recipientId, NotificationSetting.defaults(recipientId));
          boolean push = setting.allows(notice.kind().category())
              && !setting.isQuietAt(hour)
              && !alreadyPushed.contains(recipientId);
          return Notification.create(
              recipientId, familyId, notice.kind(), titleFor.apply(recipientId), notice.detail(),
              notice.actorId(), notice.targetId(), push, now);
        })
        .toList();
    notificationRepository.saveAll(notifications);
  }

  /**
   * 상태 알림만 합친다. 상태는 짧은 시간에 여러 번 바꾸는 일이 많아(밥 먹는 중 → 쉬는 중) 그대로 두면 가족 폰이 계속 울린다.
   * 창(10분) 안의 안 읽은 이전 줄은 지우고 새 줄이 최신 내용을 담는다. 이미 푸시가 나간 사람은 돌려줘서 이번에는 알림함에만 남긴다.
   * 버린 대안: 푸시를 몇 분 늦춰 모아 보내기. 보내는 쪽에 지연 큐가 필요하고, 첫 상태 변화가 늦게 도착한다.
   */
  private Set<UUID> mergeRecent(UUID familyId, Notice notice, Instant now) {
    if (notice.kind() != NotificationKind.STATUS || notice.actorId() == null) {
      return Set.of();
    }
    List<Notification> recent = notificationRepository.findAllByFamilyIdAndActorIdAndKindAndCreatedAtAfter(
        familyId, notice.actorId(), notice.kind(), now.minus(MERGE_WINDOW));
    Set<UUID> pushed = recent.stream()
        .filter(Notification::isPushStarted)
        .map(Notification::getRecipientId)
        .collect(Collectors.toSet());
    notificationRepository.deleteAll(recent.stream().filter(Notification::isUnread).toList());
    return pushed;
  }

  /**
   * 하루 한 번 보내는 알림(오늘의 질문, 기념일)의 자리를 잡는다. 그날 처음 부른 쪽만 true다.
   * (가족, 종류, 날) 기본 키에 INSERT ... ON CONFLICT DO NOTHING을 해서, 서버를 다시 켜거나 스케줄러가 겹쳐 돌아도 두 번 보내지 않는다. 부르는 쪽 트랜잭션이 롤백되면 자리도 풀려 다음 실행이 다시 보낸다.
   */
  @Transactional
  public boolean claimDaily(UUID familyId, NotificationKind kind, LocalDate day) {
    return notificationDailyRunRepository.claim(familyId, kind.name(), day) == 1;
  }

  /** 받는 사람마다 제목을 만드는 함수. {actor}를 그 사람이 부르는 호칭(없으면 본명)과 조사로 바꾼다. 호칭은 한 번에 읽어 받는 사람 수만큼 쿼리가 나가지 않게 한다. */
  private Function<UUID, String> titleFor(UUID familyId, Notice notice) {
    if (notice.actorId() == null || !notice.title().contains(ACTOR)) {
      return recipientId -> notice.title();
    }
    String name = appUserRepository.findById(notice.actorId()).map(AppUser::getName).orElse("가족");
    Map<UUID, String> nicknames = memberNicknameRepository.findAllByFamilyIdAndTargetId(familyId, notice.actorId())
        .stream()
        .collect(Collectors.toMap(MemberNickname::getViewerId, MemberNickname::getNickname));
    return recipientId -> notice.title()
        .replace(ACTOR, KoreanParticle.subject(nicknames.getOrDefault(recipientId, name)));
  }
}
