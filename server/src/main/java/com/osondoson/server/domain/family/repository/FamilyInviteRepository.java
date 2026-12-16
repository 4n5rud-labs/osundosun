package com.osondoson.server.domain.family.repository;

import com.osondoson.server.domain.family.entity.FamilyInvite;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface FamilyInviteRepository extends JpaRepository<FamilyInvite, UUID> {

  /** 같은 토큰으로 revoke되지 않은 줄은 부분 유니크 인덱스 덕분에 많아야 하나다. */
  Optional<FamilyInvite> findByTokenAndRevokedAtIsNull(String token);

  /** 아직 무효가 아닌 이 가족의 링크들(보통 하나). 새 링크를 낼 때 이전 것을 무효로 만들려고 읽는다. */
  List<FamilyInvite> findAllByFamilyIdAndRevokedAtIsNull(UUID familyId);
}
