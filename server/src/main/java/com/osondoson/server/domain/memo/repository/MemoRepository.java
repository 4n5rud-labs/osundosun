package com.osondoson.server.domain.memo.repository;

import com.osondoson.server.domain.memo.entity.Memo;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface MemoRepository extends JpaRepository<Memo, UUID> {

  /** id와 가족을 같이 조건에 넣어 다른 가족의 메모를 찾지 못하게 한다. */
  Optional<Memo> findByIdAndFamilyId(UUID id, UUID familyId);

  /** 가족의 모든 메모. 볼 사람 거르기는 서비스가 한다. */
  List<Memo> findAllByFamilyIdOrderByUpdatedAtDesc(UUID familyId);
}
