package com.osondoson.server.domain.media.repository;

import com.osondoson.server.domain.media.entity.MediaObject;
import com.osondoson.server.domain.media.entity.MediaStatus;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.springframework.data.domain.Limit;
import org.springframework.data.jpa.repository.JpaRepository;

public interface MediaObjectRepository extends JpaRepository<MediaObject, UUID> {

  /** 올리다 만(PENDING) 파일을 오래된 것부터 limit개. 정리 스케줄러가 한 번에 너무 많이 지우지 않게 끊어서 읽는다. */
  List<MediaObject> findAllByStatusAndCreatedAtBefore(MediaStatus status, Instant before, Limit limit);

  /** 한 가족의 모든 파일. FamilyPurgeJob가 저장소의 원본과 썸네일을 지우려고 읽는다. */
  List<MediaObject> findAllByFamilyId(UUID familyId);
}
