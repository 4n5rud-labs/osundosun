package com.osondoson.server.domain.family.repository;

import com.osondoson.server.domain.family.entity.FamilyMember;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface FamilyMemberRepository extends JpaRepository<FamilyMember, UUID> {

  /** 나간 사람의 줄도 나온다. 지금 구성원인지는 isActive로 따로 본다. */
  Optional<FamilyMember> findByFamilyIdAndUserId(UUID familyId, UUID userId);

  /** 지금 구성원만, 들어온 순서대로. */
  List<FamilyMember> findAllByFamilyIdAndLeftAtIsNullOrderByJoinedAtAsc(UUID familyId);

  /** 내가 지금 속한 가족들. */
  List<FamilyMember> findAllByUserIdAndLeftAtIsNullOrderByJoinedAtAsc(UUID userId);

  /** 지금 구성원 수. */
  long countByFamilyIdAndLeftAtIsNull(UUID familyId);
}
