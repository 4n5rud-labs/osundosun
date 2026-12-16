package com.osondoson.server.domain.wish.repository;

import com.osondoson.server.domain.wish.entity.WishItem;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface WishItemRepository extends JpaRepository<WishItem, UUID> {

  /** id와 가족을 같이 조건에 넣는다. 다른 가족의 위시 id를 넣어도 찾지 못하게 하려는 것이다(경로의 familyId만 바꿔 남의 것을 보는 공격 방지). */
  Optional<WishItem> findByIdAndFamilyId(UUID id, UUID familyId);

  List<WishItem> findAllByFamilyIdAndOwnerIdOrderByCreatedAtDesc(UUID familyId, UUID ownerId);

  @Query("select w.ownerId as ownerId, count(w) as count from WishItem w "
      + "where w.familyId = :familyId group by w.ownerId")
  /** 올린 사람마다 위시 개수. 한 번의 GROUP BY로 센다. */
  List<OwnerCount> countByOwner(UUID familyId);

  /** countByOwner 결과 한 줄을 받는 인터페이스 프로젝션. */
  interface OwnerCount {

    UUID getOwnerId();

    long getCount();
  }
}
