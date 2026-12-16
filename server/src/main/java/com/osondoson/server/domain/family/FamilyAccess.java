package com.osondoson.server.domain.family;

import com.osondoson.server.domain.family.entity.FamilyMember;
import com.osondoson.server.domain.family.repository.FamilyMemberRepository;
import com.osondoson.server.global.error.CustomException;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/**
 * "이 사람이 이 가족의 지금 구성원인가"를 확인한다. 가족 콘텐츠를 다루는 모든 도메인이 이 클래스를 쓴다.
 */
@Component
@RequiredArgsConstructor
public class FamilyAccess {

  private final FamilyMemberRepository familyMemberRepository;

  /**
   * 지금 구성원이면 구성원 줄을 돌려주고, 아니면 FAMILY_NOT_FOUND(404)를 던진다.
   * 가족 콘텐츠를 다루는 모든 서비스 메서드가 맨 처음 부른다. 403이 아니라 404인 이유는 FamilyErrorCode.FAMILY_NOT_FOUND 주석에 있다.
   */
  @Transactional(readOnly = true)
  public FamilyMember requireActiveMember(UUID familyId, UUID userId) {
    FamilyMember member = familyMemberRepository.findByFamilyIdAndUserId(familyId, userId)
        .orElseThrow(() -> new CustomException(FamilyErrorCode.FAMILY_NOT_FOUND));
    if (!member.isActive()) {
      throw new CustomException(FamilyErrorCode.FAMILY_NOT_FOUND);
    }
    return member;
  }

  /** 가족을 만든 사람(OWNER)인지 확인한다. 구성원 내보내기에 쓴다. */
  @Transactional(readOnly = true)
  public FamilyMember requireOwner(UUID familyId, UUID userId) {
    FamilyMember member = requireActiveMember(familyId, userId);
    if (!member.isOwner()) {
      throw new CustomException(FamilyErrorCode.NOT_FAMILY_OWNER);
    }
    return member;
  }

  /** 지금 구성원의 id, 들어온 순서대로. 함께할 사람 검사, 아직 투표 안 한 사람 계산에 쓴다. */
  @Transactional(readOnly = true)
  public List<UUID> activeMemberIds(UUID familyId) {
    return familyMemberRepository.findAllByFamilyIdAndLeftAtIsNullOrderByJoinedAtAsc(familyId)
        .stream()
        .map(FamilyMember::getUserId)
        .toList();
  }

  /** 내가 지금 들어가 있는 가족들. 내 상태처럼 가족에 묶이지 않은 일을 가족마다 알릴 때 쓴다. */
  @Transactional(readOnly = true)
  public List<UUID> activeFamilyIds(UUID userId) {
    return familyMemberRepository.findAllByUserIdAndLeftAtIsNullOrderByJoinedAtAsc(userId)
        .stream()
        .map(FamilyMember::getFamilyId)
        .toList();
  }
}
