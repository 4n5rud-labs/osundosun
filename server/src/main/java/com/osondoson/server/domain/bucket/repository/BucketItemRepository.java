package com.osondoson.server.domain.bucket.repository;

import com.osondoson.server.domain.bucket.entity.BucketItem;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface BucketItemRepository extends JpaRepository<BucketItem, UUID> {

  /** id와 가족을 같이 조건에 넣어 다른 가족의 버킷을 찾지 못하게 한다. */
  Optional<BucketItem> findByIdAndFamilyId(UUID id, UUID familyId);

  /** 가족의 모든 버킷. 화면 순서(해야 할 것 먼저)는 서비스가 다시 정렬한다. */
  List<BucketItem> findAllByFamilyIdOrderByCreatedAtDesc(UUID familyId);
}
