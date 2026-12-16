package com.osondoson.server.domain.anniversary.repository;

import com.osondoson.server.domain.anniversary.entity.AnniversaryMember;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface AnniversaryMemberRepository extends JpaRepository<AnniversaryMember, UUID> {

  /** 여러 기념일의 주인공을 한 번에. */
  List<AnniversaryMember> findAllByAnniversaryIdIn(Collection<UUID> anniversaryIds);

  /** 고치기 때 주인공을 "모두 지우고 다시 넣기"로 바꾼다. */
  @Modifying(flushAutomatically = true, clearAutomatically = true)
  @Query("delete from AnniversaryMember m where m.anniversaryId = :anniversaryId")
  void deleteAllByAnniversaryId(UUID anniversaryId);
}
