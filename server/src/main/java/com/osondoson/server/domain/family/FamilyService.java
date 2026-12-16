package com.osondoson.server.domain.family;

import com.osondoson.server.domain.family.dto.CreateFamilyRequest;
import com.osondoson.server.domain.family.dto.FamilyResponse;
import com.osondoson.server.domain.family.dto.FamilySummaryResponse;
import com.osondoson.server.domain.family.dto.MemberResponse;
import com.osondoson.server.domain.family.dto.MyFamiliesResponse;
import com.osondoson.server.domain.family.dto.RenameFamilyRequest;
import com.osondoson.server.domain.family.dto.UpdateNicknamesRequest;
import com.osondoson.server.domain.family.entity.Family;
import com.osondoson.server.domain.family.entity.FamilyMember;
import com.osondoson.server.domain.family.entity.MemberNickname;
import com.osondoson.server.domain.family.repository.FamilyInviteRepository;
import com.osondoson.server.domain.family.repository.FamilyMemberRepository;
import com.osondoson.server.domain.family.repository.FamilyRepository;
import com.osondoson.server.domain.family.repository.MemberNicknameRepository;
import com.osondoson.server.domain.auth.AuthErrorCode;
import com.osondoson.server.domain.user.entity.AppUser;
import com.osondoson.server.domain.user.repository.AppUserRepository;
import com.osondoson.server.global.error.CustomException;
import java.time.Clock;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 가족과 구성원 관리. 초대 링크는 FamilyInviteService, "구성원인가" 확인은 FamilyAccess로 나눴다.
 * findFamily와 requireNamedUser는 다른 도메인 서비스도 쓰므로 public이다.
 */
@Service
@RequiredArgsConstructor
public class FamilyService {

  private final FamilyRepository familyRepository;
  private final FamilyMemberRepository familyMemberRepository;
  private final MemberNicknameRepository memberNicknameRepository;
  private final FamilyInviteRepository familyInviteRepository;
  private final AppUserRepository appUserRepository;
  private final FamilyAccess familyAccess;
  private final Clock clock;

  /**
   * FamilyController.create가 부른다. 이름을 정하지 않은 사용자는 PROFILE_REQUIRED(409)로 막는다.
   * 시간대는 기본 Asia/Seoul로 시작한다(해외 가족은 나중에 설정으로 바꿀 수 있게 열어 둔 칸).
   */
  @Transactional
  public FamilyResponse create(UUID userId, CreateFamilyRequest request) {
    requireNamedUser(userId);
    Instant now = Instant.now(clock);
    Family family = familyRepository.save(Family.create(request.name().strip(), userId, now));
    familyMemberRepository.save(FamilyMember.owner(family.getId(), userId, now));
    return toResponse(family, userId);
  }

  /** FamilyController.getMyFamilies가 부른다. 들어온 순서대로, 지워진 가족은 빼고 돌려준다. */
  @Transactional(readOnly = true)
  public MyFamiliesResponse getMyFamilies(UUID userId) {
    List<UUID> familyIds = familyMemberRepository.findAllByUserIdAndLeftAtIsNullOrderByJoinedAtAsc(userId)
        .stream()
        .map(FamilyMember::getFamilyId)
        .toList();
    Map<UUID, Family> familiesById = familyRepository.findAllByIdInAndDeletedAtIsNull(familyIds)
        .stream()
        .collect(Collectors.toMap(Family::getId, Function.identity()));
    // 가족은 많아야 몇 개라 구성원 수는 가족마다 세어도 충분하다.
    List<FamilySummaryResponse> families = familyIds.stream()
        .filter(familiesById::containsKey)
        .map(familiesById::get)
        .map(family -> new FamilySummaryResponse(
            family.getId(),
            family.getName(),
            familyMemberRepository.countByFamilyIdAndLeftAtIsNull(family.getId())))
        .toList();
    return new MyFamiliesResponse(families);
  }

  /** FamilyController.getFamily와 FamilyInviteService.accept가 부른다. */
  @Transactional(readOnly = true)
  public FamilyResponse getFamily(UUID familyId, UUID userId) {
    familyAccess.requireActiveMember(familyId, userId);
    return toResponse(findFamily(familyId), userId);
  }

  /** 가족 이름은 구성원 누구나 바꿀 수 있다. */
  @Transactional
  public FamilyResponse rename(UUID familyId, UUID userId, RenameFamilyRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    Family family = findFamily(familyId);
    family.rename(request.name().strip(), Instant.now(clock));
    return toResponse(family, userId);
  }

  /**
   * FamilyController.updateNicknames가 부른다. 보낸 사람만 바꾸고 나머지 호칭은 그대로 둔다.
   * 빈 호칭은 "지우기"로 처리해 줄을 지운다. 빈 문자열을 저장하면 앱이 본명 대신 빈칸을 보여 주게 되기 때문이다.
   * 기존 호칭을 한 번에 Map으로 읽어 두는 이유: 사람마다 조회하면 구성원 수만큼 SELECT가 나간다.
   */
  @Transactional
  public FamilyResponse updateNicknames(UUID familyId, UUID viewerId, UpdateNicknamesRequest request) {
    familyAccess.requireActiveMember(familyId, viewerId);
    Instant now = Instant.now(clock);
    Map<UUID, MemberNickname> existingByTarget = memberNicknameRepository
        .findAllByFamilyIdAndViewerId(familyId, viewerId)
        .stream()
        .collect(Collectors.toMap(MemberNickname::getTargetId, Function.identity()));

    for (UpdateNicknamesRequest.Item item : request.nicknames()) {
      UUID targetId = item.targetUserId();
      requireNicknameTarget(familyId, viewerId, targetId);
      MemberNickname existing = existingByTarget.get(targetId);
      String nickname = item.nickname() == null ? "" : item.nickname().strip();

      if (nickname.isEmpty()) {
        if (existing != null) {
          memberNicknameRepository.delete(existing);
          existingByTarget.remove(targetId);
        }
        continue;
      }
      if (existing != null) {
        existing.change(nickname, now);
        continue;
      }
      MemberNickname created = MemberNickname.create(familyId, viewerId, targetId, nickname, now);
      existingByTarget.put(targetId, memberNicknameRepository.save(created));
    }
    return toResponse(findFamily(familyId), viewerId);
  }

  /**
   * FamilyController.removeMember가 부른다. 내보내기는 가족을 만든 사람만 할 수 있다.
   * 내보낸 뒤 살아 있는 초대 링크를 모두 무효로 만든다. 링크는 24시간 동안 여러 명이 쓸 수 있어서,
   * 그대로 두면 내보낸 사람이 같은 링크로 바로 돌아온다. 남은 가족은 새 링크를 받으면 된다.
   */
  @Transactional
  public void removeMember(UUID familyId, UUID ownerId, UUID targetId) {
    lockFamily(familyId);
    familyAccess.requireOwner(familyId, ownerId);
    if (ownerId.equals(targetId)) {
      throw new CustomException(FamilyErrorCode.CANNOT_REMOVE_SELF);
    }
    FamilyMember target = familyMemberRepository.findByFamilyIdAndUserId(familyId, targetId)
        .filter(FamilyMember::isActive)
        .orElseThrow(() -> new CustomException(FamilyErrorCode.MEMBER_NOT_FOUND));
    Instant now = Instant.now(clock);
    target.removeBy(ownerId, now);
    familyInviteRepository.findAllByFamilyIdAndRevokedAtIsNull(familyId)
        .forEach(invite -> invite.revoke(now));
  }

  /**
   * 만든 사람이 나가면 가장 먼저 들어온 구성원이 넘겨받는다. 마지막 사람이 나가면 가족을 지운다.
   */
  @Transactional
  public void leave(UUID familyId, UUID userId) {
    lockFamily(familyId);
    FamilyMember me = familyAccess.requireActiveMember(familyId, userId);
    Instant now = Instant.now(clock);
    boolean wasOwner = me.isOwner();
    me.leave(now);
    me.demoteToMember();
    // OWNER 부분 유니크 인덱스와 부딪히지 않게, 새 OWNER를 정하기 전에 내 줄부터 반영한다.
    familyMemberRepository.saveAndFlush(me);

    List<FamilyMember> remaining =
        familyMemberRepository.findAllByFamilyIdAndLeftAtIsNullOrderByJoinedAtAsc(familyId);
    if (remaining.isEmpty()) {
      Family family = findFamily(familyId);
      family.delete(now);
      familyInviteRepository.findAllByFamilyIdAndRevokedAtIsNull(familyId)
          .forEach(invite -> invite.revoke(now));
      return;
    }
    if (wasOwner) {
      remaining.getFirst().promoteToOwner();
    }
  }

  /**
   * 가족 응답을 만든다. 구성원, 사용자, 호칭을 각각 한 번씩만 읽고 메모리에서 합친다(N+1 회피).
   * 연관 매핑(@ManyToOne) 없이 id만 들고 있는 구조라 조합은 이렇게 서비스에서 한다.
   */
  private FamilyResponse toResponse(Family family, UUID viewerId) {
    List<FamilyMember> members =
        familyMemberRepository.findAllByFamilyIdAndLeftAtIsNullOrderByJoinedAtAsc(family.getId());
    List<UUID> userIds = members.stream().map(FamilyMember::getUserId).toList();
    Map<UUID, AppUser> usersById = appUserRepository.findAllById(userIds)
        .stream()
        .collect(Collectors.toMap(AppUser::getId, Function.identity()));
    Map<UUID, String> nicknamesByTarget = memberNicknameRepository
        .findAllByFamilyIdAndViewerId(family.getId(), viewerId)
        .stream()
        .collect(Collectors.toMap(MemberNickname::getTargetId, MemberNickname::getNickname));

    List<MemberResponse> memberResponses = members.stream()
        .map(member -> new MemberResponse(
            member.getUserId(),
            usersById.get(member.getUserId()).getName(),
            nicknamesByTarget.get(member.getUserId()),
            usersById.get(member.getUserId()).getColor(),
            member.getRole(),
            member.getJoinedAt(),
            member.getUserId().equals(viewerId)))
        .toList();
    FamilyMember me = members.stream()
        .filter(member -> member.getUserId().equals(viewerId))
        .findFirst()
        .orElseThrow(() -> new CustomException(FamilyErrorCode.FAMILY_NOT_FOUND));
    return new FamilyResponse(
        family.getId(), family.getName(), family.getTimezone(), me.getRole(), memberResponses);
  }

  /** 호칭 대상이 나 자신이 아니고, 지금 이 가족의 구성원인지 확인한다. 나간 사람에게 호칭을 새로 붙이는 것도 막는다. */
  private void requireNicknameTarget(UUID familyId, UUID viewerId, UUID targetId) {
    if (viewerId.equals(targetId)) {
      throw new CustomException(FamilyErrorCode.NICKNAME_TARGET_INVALID);
    }
    boolean isActiveMember = familyMemberRepository.findByFamilyIdAndUserId(familyId, targetId)
        .map(FamilyMember::isActive)
        .orElse(false);
    if (!isActiveMember) {
      throw new CustomException(FamilyErrorCode.NICKNAME_TARGET_INVALID);
    }
  }

  /**
   * 가족 줄을 트랜잭션 끝까지 잠근다(SELECT ... FOR UPDATE). leave, removeMember, FamilyInviteService.accept가 맨 먼저 부른다.
   * 구성원 목록을 읽고 그 결과로 판단하는 일(마지막 사람인지, 누구에게 넘길지, 인원이 찼는지)이 동시에 두 번 돌면
   * 서로의 변경을 못 보고 잘못 판단한다. 가족 줄 하나를 잠가 같은 가족의 구성원 변경을 한 줄로 세운다.
   * 지워진 가족이면 FAMILY_NOT_FOUND를 던진다.
   */
  public Family lockFamily(UUID familyId) {
    return familyRepository.findActiveForUpdate(familyId)
        .orElseThrow(() -> new CustomException(FamilyErrorCode.FAMILY_NOT_FOUND));
  }

  /** 가족을 찾는다. 지워진 가족도 없는 것으로 본다. 여러 도메인이 가족 시간대를 읽을 때 쓴다. */
  public Family findFamily(UUID familyId) {
    Family family = familyRepository.findById(familyId)
        .orElseThrow(() -> new CustomException(FamilyErrorCode.FAMILY_NOT_FOUND));
    if (family.isDeleted()) {
      throw new CustomException(FamilyErrorCode.FAMILY_NOT_FOUND);
    }
    return family;
  }

  /** 가족 화면은 본명을 보여 주므로, 이름을 정하지 않은 사람은 가족을 만들거나 들어갈 수 없다. */
  public AppUser requireNamedUser(UUID userId) {
    AppUser user = appUserRepository.findById(userId)
        .orElseThrow(() -> new CustomException(AuthErrorCode.TOKEN_INVALID));
    if (user.getName() == null) {
      throw new CustomException(FamilyErrorCode.PROFILE_REQUIRED);
    }
    return user;
  }
}
