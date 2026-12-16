package com.osondoson.server.domain.bucket.repository;

import com.osondoson.server.domain.bucket.entity.BucketMeToo;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface BucketMeTooRepository extends JpaRepository<BucketMeToo, UUID> {

  /** 여러 버킷의 "나도"를 한 번에, 누른 순서대로. */
  List<BucketMeToo> findAllByBucketItemIdInOrderByCreatedAtAsc(Collection<UUID> bucketItemIds);

  /** 하트를 빠르게 두 번 눌러도 유니크 위반 없이 한 줄만 남긴다. */
  @Modifying(flushAutomatically = true)
  @Query(
      value = "INSERT INTO bucket_me_too (id, bucket_item_id, user_id, created_at) "
          + "VALUES (gen_random_uuid(), :bucketItemId, :userId, :now) "
          + "ON CONFLICT (bucket_item_id, user_id) DO NOTHING",
      nativeQuery = true)
  void insertIfAbsent(UUID bucketItemId, UUID userId, Instant now);

  /** 내 "나도"를 뺀다. 없어도 에러 없이 지나간다(두 번 눌러도 같은 결과). */
  @Modifying
  @Query("delete from BucketMeToo m where m.bucketItemId = :bucketItemId and m.userId = :userId")
  void deleteByBucketItemIdAndUserId(UUID bucketItemId, UUID userId);
}
