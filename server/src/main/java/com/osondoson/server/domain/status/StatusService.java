package com.osondoson.server.domain.status;

import com.osondoson.server.domain.family.FamilyAccess;
import com.osondoson.server.domain.family.entity.Family;
import com.osondoson.server.domain.status.dto.FamilyStatusesResponse;
import com.osondoson.server.domain.status.dto.MemberStatusResponse;
import com.osondoson.server.domain.status.dto.UpdateStatusRequest;
import com.osondoson.server.domain.status.entity.CurrentStatus;
import com.osondoson.server.domain.status.entity.StatusDuration;
import com.osondoson.server.domain.status.entity.StatusOption;
import com.osondoson.server.domain.status.entity.StatusReaction;
import com.osondoson.server.domain.status.repository.CurrentStatusRepository;
import com.osondoson.server.domain.status.repository.StatusReactionRepository;
import com.osondoson.server.domain.notification.Notifier;
import com.osondoson.server.domain.notification.entity.NotificationKind;
import com.osondoson.server.global.error.CustomException;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 내 상태 공유. 상태는 가족이 아니라 사람에 붙는다(본가와 처가에 같은 상태가 보인다). 그래서 저장은 사람마다 한 줄이고,
 * 알림은 내가 속한 가족마다 따로 보낸다.
 */
@Service
@RequiredArgsConstructor
public class StatusService {

  /** 상태는 사람에 붙고 가족마다 시간대가 다를 수 있어서, "오늘 하루"는 기본 시간대 자정까지로 정했다. */
  private static final ZoneId STATUS_ZONE = ZoneId.of(Family.DEFAULT_TIMEZONE);

  private final CurrentStatusRepository currentStatusRepository;
  private final StatusReactionRepository statusReactionRepository;
  private final FamilyAccess familyAccess;
  private final Notifier notifier;
  private final Clock clock;

  /** StatusController.getFamilyStatuses가 부른다. 구성원 상태를 한 번에 읽고, 정하지 않았거나 만료된 사람은 빈 상태로 넣는다. */
  @Transactional(readOnly = true)
  public FamilyStatusesResponse getFamilyStatuses(UUID familyId, UUID userId) {
    familyAccess.requireActiveMember(familyId, userId);
    Instant now = Instant.now(clock);
    List<UUID> memberIds = familyAccess.activeMemberIds(familyId)
        .stream()
        .sorted(Comparator.comparing((UUID memberId) -> !memberId.equals(userId)))
        .toList();
    Map<UUID, CurrentStatus> statuses = currentStatusRepository.findAllById(memberIds)
        .stream()
        .collect(Collectors.toMap(CurrentStatus::getUserId, Function.identity()));
    List<MemberStatusResponse> responses = memberIds.stream()
        .map(memberId -> toResponse(memberId, statuses.get(memberId), userId, now))
        .toList();
    return new FamilyStatusesResponse(responses);
  }

  /** StatusController.updateMyStatus가 부른다. 같은 묶음에서 두 개를 고르면 STATUS_GROUP_DUPLICATE로 막는다. 바뀐 내 상태를 돌려준다. */
  @Transactional
  public MemberStatusResponse updateMyStatus(UUID userId, UpdateStatusRequest request) {
    List<StatusOption> options = request.options().stream().distinct().toList();
    long groups = options.stream().map(StatusOption::group).distinct().count();
    if (groups != options.size()) {
      throw new CustomException(StatusErrorCode.STATUS_GROUP_DUPLICATE);
    }
    Instant now = Instant.now(clock);
    CurrentStatus status = currentStatusRepository.findById(userId)
        .orElseGet(() -> CurrentStatus.of(userId));
    status.change(options, blankToNull(request.note()), request.duration(),
        expiresAt(request.duration(), now), now);
    currentStatusRepository.save(status);
    notifyStatusChange(userId, options, blankToNull(request.note()));
    return toResponse(userId, status, userId, now);
  }

  /** StatusController.sendHeart가 부른다. 나에게 보내거나 다른 가족 사람에게 보내는 것은 막는다. 받는 사람에게만 알림이 간다. */
  @Transactional
  public void sendHeart(UUID familyId, UUID userId, UUID targetId) {
    requireOtherMember(familyId, userId, targetId);
    statusReactionRepository.save(StatusReaction.heart(familyId, userId, targetId, Instant.now(clock)));
    notifier.toMembers(familyId, List.of(targetId), new Notifier.Notice(
        NotificationKind.REACTION, userId, null, "{actor} 내 상태에 하트를 보냈어요", null));
  }

  /** StatusController.sendReply가 부른다. 답장 글은 알림 본문에도 그대로 넣는다. */
  @Transactional
  public void sendReply(UUID familyId, UUID userId, UUID targetId, String text) {
    requireOtherMember(familyId, userId, targetId);
    statusReactionRepository.save(
        StatusReaction.reply(familyId, userId, targetId, text.strip(), Instant.now(clock)));
    notifier.toMembers(familyId, List.of(targetId), new Notifier.Notice(
        NotificationKind.REACTION, userId, null, "{actor} 내 상태에 한마디를 남겼어요", text.strip()));
  }

  /** 상태를 비우면 알리지 않는다("상태를 지웠어요" 알림은 가족에게 쓸모가 없다). 내가 들어간 가족마다 따로 알린다. */
  private void notifyStatusChange(UUID userId, List<StatusOption> options, String note) {
    if (options.isEmpty()) {
      return;
    }
    String detail = options.stream().map(StatusOption::label).collect(Collectors.joining(", "));
    if (note != null) {
      detail = detail + ", \"" + note + "\"";
    }
    for (UUID familyId : familyAccess.activeFamilyIds(userId)) {
      notifier.toOthers(familyId, new Notifier.Notice(
          NotificationKind.STATUS, userId, null, "{actor} 상태를 바꿨어요", detail));
    }
  }

  private void requireOtherMember(UUID familyId, UUID userId, UUID targetId) {
    familyAccess.requireActiveMember(familyId, userId);
    if (targetId.equals(userId) || !familyAccess.activeMemberIds(familyId).contains(targetId)) {
      throw new CustomException(StatusErrorCode.STATUS_TARGET_INVALID);
    }
  }

  /** 유지 시간으로 만료 시각을 계산한다. UNTIL_CHANGED는 null(만료 없음). */
  private static Instant expiresAt(StatusDuration duration, Instant now) {
    if (duration == StatusDuration.ONE_HOUR) {
      return now.plus(Duration.ofHours(1));
    }
    if (duration == StatusDuration.TODAY) {
      return LocalDate.ofInstant(now, STATUS_ZONE).plusDays(1).atStartOfDay(STATUS_ZONE).toInstant();
    }
    return null;
  }

  /** 상태 응답. 줄이 없거나 만료됐으면 options는 빈 목록, 나머지는 null로 채운다(앱이 "아직 없어요"로 보여 준다). */
  private static MemberStatusResponse toResponse(
      UUID memberId, CurrentStatus status, UUID viewerId, Instant now) {
    boolean me = memberId.equals(viewerId);
    if (status == null || status.isExpired(now)) {
      return new MemberStatusResponse(memberId, List.of(), null, null, null, null, me);
    }
    return new MemberStatusResponse(
        memberId,
        status.options(),
        status.getNote(),
        status.getDuration(),
        status.getUpdatedAt(),
        status.getExpiresAt(),
        me);
  }

  private static String blankToNull(String value) {
    if (value == null || value.isBlank()) {
      return null;
    }
    return value.strip();
  }
}
