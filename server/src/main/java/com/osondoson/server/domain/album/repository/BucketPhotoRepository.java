package com.osondoson.server.domain.album.repository;

import com.osondoson.server.domain.album.entity.BucketPhoto;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface BucketPhotoRepository extends JpaRepository<BucketPhoto, UUID> {

  /** 여러 버킷의 사진 연결을 한 번에, 올린 순서대로. */
  List<BucketPhoto> findAllByBucketItemIdInOrderBySortOrderAsc(Collection<UUID> bucketItemIds);
}
