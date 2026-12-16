package com.osondoson.server.domain.family.repository;

import com.osondoson.server.domain.family.entity.Family;
import jakarta.persistence.LockModeType;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.domain.Limit;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface FamilyRepository extends JpaRepository<Family, UUID> {

  /** id 목록 중 지워지지 않은 가족. 내 가족 목록에 쓴다. */
  List<Family> findAllByIdInAndDeletedAtIsNull(List<UUID> ids);

  /**
   * 가족 한 줄을 SELECT ... FOR UPDATE로 잠근다. FamilyService.lockFamily가 부른다.
   * 구성원이 바뀌는 일(나가기, 내보내기, 링크로 들어오기)은 모두 이 잠금을 먼저 잡는다.
   * 잠그지 않으면 마지막 두 명이 동시에 나갈 때 서로를 "남은 사람"으로 보고 둘 다 나가, 구성원 0명인데 지워지지 않은 가족이 남는다.
   * 가족 단위 잠금이라 다른 가족의 요청과는 부딪히지 않는다.
   */
  @Lock(LockModeType.PESSIMISTIC_WRITE)
  @Query("select f from Family f where f.id = :id and f.deletedAt is null")
  Optional<Family> findActiveForUpdate(@Param("id") UUID id);

  /** 하루 한 번 알림을 가족마다 보낼 때 쓴다. */
  List<Family> findAllByDeletedAtIsNull();

  /** 지운 지 오래된 가족의 id. FamilyPurgeJob가 완전히 지울 대상을 고른다(idx_family_deleted_at). */
  @Query("select f.id from Family f where f.deletedAt < :before order by f.deletedAt")
  List<UUID> findIdsDeletedBefore(@Param("before") Instant before, Limit limit);

  /**
   * 가족 한 줄을 DB에서 지운다. 가족에 딸린 줄은 V11의 ON DELETE CASCADE로 같이 지워진다.
   * deleted_at 조건을 다시 거는 이유: 대상을 고른 뒤 지우기 전 사이에 무언가 바뀌었어도 지워진 가족만 지우려고다.
   * 엔티티 delete가 아니라 SQL 한 줄로 쓴 이유: 이 프로젝트는 연관 매핑 없이 UUID만 들고 있어 JPA가 자식 줄을 모른다.
   * 자식 줄은 DB의 CASCADE에 맡기는 것이 가장 단순하고, 표가 늘어도 여기를 고칠 일이 없다(V11에서 새 표의 외래 키만 CASCADE로 만들면 된다).
   */
  @Modifying
  @Query(value = "DELETE FROM family WHERE id = :id AND deleted_at < :before", nativeQuery = true)
  int purge(@Param("id") UUID id, @Param("before") Instant before);
}
