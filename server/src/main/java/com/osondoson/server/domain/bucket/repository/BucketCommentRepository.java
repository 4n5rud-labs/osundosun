package com.osondoson.server.domain.bucket.repository;

import com.osondoson.server.domain.bucket.entity.BucketComment;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface BucketCommentRepository extends JpaRepository<BucketComment, UUID> {

  /** 여러 버킷의 한마디를 한 번에, 쓴 순서대로. */
  List<BucketComment> findAllByBucketItemIdInOrderByCreatedAtAsc(Collection<UUID> bucketItemIds);

  /** 경로의 버킷에 속한 한마디만 찾는다. */
  Optional<BucketComment> findByIdAndBucketItemId(UUID id, UUID bucketItemId);
}
