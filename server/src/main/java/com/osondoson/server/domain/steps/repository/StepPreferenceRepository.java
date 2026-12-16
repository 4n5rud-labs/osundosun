package com.osondoson.server.domain.steps.repository;

import com.osondoson.server.domain.steps.entity.StepPreference;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface StepPreferenceRepository extends JpaRepository<StepPreference, UUID> {

  /** 이 가족에서 내 걸음 설정. 없으면 서비스가 기본값을 쓴다. */
  Optional<StepPreference> findByFamilyIdAndUserId(UUID familyId, UUID userId);

  /** 가족 전체 설정. 나누기를 끈 사람을 빼려고 읽는다. */
  List<StepPreference> findAllByFamilyId(UUID familyId);
}
