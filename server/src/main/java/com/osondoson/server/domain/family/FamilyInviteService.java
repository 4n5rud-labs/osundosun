package com.osondoson.server.domain.family;

import com.osondoson.server.domain.family.dto.FamilyResponse;
import com.osondoson.server.domain.family.dto.InvitePreviewResponse;
import com.osondoson.server.domain.family.dto.CurrentInviteResponse;
import com.osondoson.server.domain.family.dto.InviteResponse;
import com.osondoson.server.domain.family.entity.Family;
import com.osondoson.server.domain.family.entity.FamilyInvite;
import com.osondoson.server.domain.family.entity.FamilyMember;
import com.osondoson.server.domain.family.repository.FamilyInviteRepository;
import com.osondoson.server.domain.family.repository.FamilyMemberRepository;
import com.osondoson.server.domain.notification.Notifier;
import com.osondoson.server.domain.notification.entity.NotificationKind;
import com.osondoson.server.global.error.CustomException;
import java.security.SecureRandom;
import java.time.Clock;
import java.time.Instant;
import java.util.Base64;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.regex.Pattern;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 초대 링크 발급과 사용.
 *
 * <p>링크로 바꾼 이유(결정 2026-11-04): 가족 단톡방에 링크 하나를 올리면 누르기만 하면 되고, 숫자를 옮겨 적다 틀릴 일이 없다.
 * 토큰은 16바이트(128비트) 난수라 추측으로 맞힐 수 없다. 그래서 6자리 숫자 때 있던 시도 횟수 제한(InviteAttemptLimiter)은 뺐다.
 *
 * <p>흐름: issue로 링크를 받아 앱이 공유한다. 받은 사람이 링크를 누르면 앱이 열려(App Links) preview로 가족 이름을 보여 주고,
 * "들어가기"에서 accept를 부른다. 앱이 없으면 InviteLinkController의 안내 페이지가 열린다.
 */
@Service
@RequiredArgsConstructor
public class FamilyInviteService {

  /** base64url 글자 22개. 이 모양이 아니면 DB를 보지 않고 바로 거른다. */
  static final Pattern TOKEN_PATTERN = Pattern.compile("^[A-Za-z0-9_-]{" + FamilyInvite.TOKEN_LENGTH + "}$");
  private static final int TOKEN_BYTES = 16;
  /**
   * 한 가족의 최대 인원. 링크에 승인 단계가 없어서, 링크가 단체방에 잘못 퍼져도 끝없이 들어오지 못하게 막는 상한이다.
   * 대가족(20명 이상)도 넉넉히 들어가는 값으로 잡았다.
   */
  static final int MAX_MEMBERS = 50;

  private final FamilyInviteRepository familyInviteRepository;
  private final FamilyMemberRepository familyMemberRepository;
  private final FamilyService familyService;
  private final FamilyAccess familyAccess;
  private final InviteProperties inviteProperties;
  private final Notifier notifier;
  private final Clock clock;
  private final SecureRandom random = new SecureRandom();

  /** FamilyController.issueInvite가 부른다. 새 링크와 만료 시각을 돌려준다. 구성원이면 누구나 낼 수 있다. */
  @Transactional
  public InviteResponse issue(UUID familyId, UUID userId) {
    familyAccess.requireActiveMember(familyId, userId);
    familyService.findFamily(familyId);
    Instant now = Instant.now(clock);
    familyInviteRepository.findAllByFamilyIdAndRevokedAtIsNull(familyId)
        .forEach(invite -> invite.revoke(now));
    familyInviteRepository.flush();

    FamilyInvite invite = familyInviteRepository.save(FamilyInvite.issue(familyId, userId, newToken(), now));
    return InviteResponse.from(invite, inviteProperties.linkFor(invite.getToken()));
  }

  /**
   * 초대 화면이 다시 열릴 때 쓴다. 아직 쓸 수 있는 링크가 없으면 token이 비어 있고, 앱은 새 링크를 받는다.
   */
  @Transactional(readOnly = true)
  public CurrentInviteResponse current(UUID familyId, UUID userId) {
    familyAccess.requireActiveMember(familyId, userId);
    Instant now = Instant.now(clock);
    Optional<FamilyInvite> usable = familyInviteRepository.findAllByFamilyIdAndRevokedAtIsNull(familyId)
        .stream()
        .filter(invite -> invite.isUsable(now))
        .findFirst();
    if (usable.isEmpty()) {
      return new CurrentInviteResponse(null, null, null, List.of());
    }
    FamilyInvite invite = usable.get();
    List<UUID> joined = familyMemberRepository.findAllByFamilyIdAndLeftAtIsNullOrderByJoinedAtAsc(familyId)
        .stream()
        .filter(member -> invite.getId().equals(member.getInviteId()))
        .map(FamilyMember::getUserId)
        .toList();
    return new CurrentInviteResponse(
        invite.getToken(), inviteProperties.linkFor(invite.getToken()), invite.getExpiresAt(), joined);
  }

  /**
   * InviteController.preview가 부른다. 들어가기 전 확인용이라 구성원 이름은 보여 주지 않고 인원만 준다.
   * 링크가 엉뚱한 사람에게 전달됐을 때 가족 정보를 덜 드러내려고다.
   */
  @Transactional(readOnly = true)
  public InvitePreviewResponse preview(String token) {
    FamilyInvite invite = findUsableInvite(token);
    Family family = familyService.findFamily(invite.getFamilyId());
    long memberCount = familyMemberRepository.countByFamilyIdAndLeftAtIsNull(family.getId());
    return new InvitePreviewResponse(family.getId(), family.getName(), memberCount);
  }

  /**
   * InviteController.accept가 부른다. 들어간 뒤 다른 가족에게 "호칭을 정해 주세요" 알림을 보낸다.
   * 알림 전에 flush하는 이유: Notifier가 받는 사람 목록을 DB에서 읽는데, 새 구성원 줄이 아직 반영되지 않으면 목록이 어긋난다.
   */
  @Transactional
  public FamilyResponse accept(String token, UUID userId) {
    FamilyInvite invite = findUsableInvite(token);
    UUID familyId = invite.getFamilyId();
    // 같은 사람이 "들어가기"를 두 번 누르거나 여러 명이 동시에 들어와도 인원 확인과 INSERT가 한 줄로 서게 가족 줄을 잠근다.
    familyService.lockFamily(familyId);
    String name = familyService.requireNamedUser(userId).getName();
    Instant now = Instant.now(clock);

    Optional<FamilyMember> existing = familyMemberRepository.findByFamilyIdAndUserId(familyId, userId);
    if (existing.isPresent() && existing.get().isActive()) {
      throw new CustomException(FamilyErrorCode.ALREADY_FAMILY_MEMBER);
    }
    if (familyMemberRepository.countByFamilyIdAndLeftAtIsNull(familyId) >= MAX_MEMBERS) {
      throw new CustomException(FamilyErrorCode.FAMILY_FULL);
    }
    if (existing.isPresent()) {
      FamilyMember member = existing.get();
      // 내보내진 사람은 내보낸 뒤에 새로 만든 링크로만 돌아올 수 있다. 내보낼 때 링크를 모두 무효로 만들지만(FamilyService.removeMember),
      // 그 순간 이미 링크 화면을 열어 둔 경우까지 막으려고 링크 만든 시각을 한 번 더 본다.
      if (member.isRemoved() && invite.getCreatedAt().isBefore(member.getLeftAt())) {
        throw new CustomException(FamilyErrorCode.INVITE_LINK_INVALID);
      }
      member.rejoin(invite.getId(), now);
    } else {
      familyMemberRepository.save(FamilyMember.member(familyId, userId, invite.getId(), now));
    }
    familyMemberRepository.flush();
    notifier.toOthers(familyId, new Notifier.Notice(
        NotificationKind.NEW_MEMBER, userId, null,
        name + "님이 들어왔어요. 뭐라고 부를까요?", "호칭을 정해 주세요."));
    return familyService.getFamily(familyId, userId);
  }

  /**
   * 모양이 틀리거나 없거나 무효가 된 링크는 INVITE_LINK_INVALID(404), 진짜 링크인데 24시간이 지났으면 INVITE_EXPIRED(410)다.
   * 둘을 나눈 이유: 앱이 만료된 경우에만 "가족에게 새 링크를 받아 주세요" 실패 화면을 띄운다.
   */
  private FamilyInvite findUsableInvite(String token) {
    if (token == null || !TOKEN_PATTERN.matcher(token).matches()) {
      throw new CustomException(FamilyErrorCode.INVITE_LINK_INVALID);
    }
    FamilyInvite invite = familyInviteRepository.findByTokenAndRevokedAtIsNull(token)
        .orElseThrow(() -> new CustomException(FamilyErrorCode.INVITE_LINK_INVALID));
    if (!invite.isUsable(Instant.now(clock))) {
      throw new CustomException(FamilyErrorCode.INVITE_EXPIRED);
    }
    return invite;
  }

  /**
   * 16바이트 난수를 base64url(패딩 없음)로 바꾼 22글자. URL에 그대로 넣을 수 있는 글자만 나온다.
   * 겹칠 확률은 2의 128제곱 분의 1 수준이라 숫자 때처럼 다시 뽑는 반복이 없다. 만에 하나 겹치면 부분 유니크 인덱스가 막는다.
   */
  private String newToken() {
    byte[] bytes = new byte[TOKEN_BYTES];
    random.nextBytes(bytes);
    return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
  }
}
