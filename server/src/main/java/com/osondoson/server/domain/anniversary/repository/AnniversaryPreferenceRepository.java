package com.osondoson.server.domain.anniversary.repository;

import com.osondoson.server.domain.anniversary.entity.AnniversaryPreference;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface AnniversaryPreferenceRepository extends JpaRepository<AnniversaryPreference, UUID> {

  /** 이 가족에서 내 기념일 알림 설정. */
  Optional<AnniversaryPreference> findByFamilyIdAndUserId(UUID familyId, UUID userId);

  /** 한 가족의 설정 줄 전부. AnniversaryReminderJob이 구성원마다 따로 읽지 않고 한 번에 읽는다. */
  List<AnniversaryPreference> findAllByFamilyId(UUID familyId);
}
