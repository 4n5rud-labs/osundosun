package com.osondoson.server.domain.bucket.repository;

import com.osondoson.server.domain.bucket.entity.BucketParticipant;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface BucketParticipantRepository extends JpaRepository<BucketParticipant, UUID> {

  /** 여러 버킷의 함께할 사람을 한 번에. */
  List<BucketParticipant> findAllByBucketItemIdIn(Collection<UUID> bucketItemIds);

  /** 고치기 때 함께할 사람을 "모두 지우고 다시 넣기"로 바꾼다. clearAutomatically는 지운 줄이 영속성 컨텍스트에 남아 다시 보이지 않게 한다. */
  @Modifying(flushAutomatically = true, clearAutomatically = true)
  @Query("delete from BucketParticipant p where p.bucketItemId = :bucketItemId")
  void deleteAllByBucketItemId(UUID bucketItemId);
}
