package com.osondoson.server.domain.family.repository;

import com.osondoson.server.domain.family.entity.MemberNickname;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface MemberNicknameRepository extends JpaRepository<MemberNickname, UUID> {

  /** 내가 정한 호칭 전부. 가족 응답의 nickname을 채울 때 쓴다. */
  List<MemberNickname> findAllByFamilyIdAndViewerId(UUID familyId, UUID viewerId);

  /** 한 사람을 가족 각자가 부르는 호칭. 알림 글을 받는 사람마다 다르게 쓸 때 쓴다. */
  List<MemberNickname> findAllByFamilyIdAndTargetId(UUID familyId, UUID targetId);
}
