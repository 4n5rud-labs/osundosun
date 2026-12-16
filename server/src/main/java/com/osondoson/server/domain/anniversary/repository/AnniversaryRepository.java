package com.osondoson.server.domain.anniversary.repository;

import com.osondoson.server.domain.anniversary.entity.Anniversary;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface AnniversaryRepository extends JpaRepository<Anniversary, UUID> {

  /** id와 가족을 같이 조건에 넣어 다른 가족의 기념일을 찾지 못하게 한다. */
  Optional<Anniversary> findByIdAndFamilyId(UUID id, UUID familyId);

  /** 가족의 모든 기념일. 다음 날짜 계산이 음력 변환을 거쳐서 DB 정렬 대신 서비스가 정렬한다. */
  List<Anniversary> findAllByFamilyId(UUID familyId);
}
