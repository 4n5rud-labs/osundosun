package com.osondoson.server.domain.album.repository;

import com.osondoson.server.domain.album.entity.PhotoComment;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface PhotoCommentRepository extends JpaRepository<PhotoComment, UUID> {

  /** 사진 상세의 댓글, 쓴 순서대로. */
  List<PhotoComment> findAllByPhotoIdOrderByCreatedAtAsc(UUID photoId);

  /** 경로의 사진에 속한 댓글만 찾는다. */
  Optional<PhotoComment> findByIdAndPhotoId(UUID id, UUID photoId);

  /** countByPhoto 결과 한 줄을 받는 인터페이스 프로젝션. */
  interface PhotoCount {
    UUID getPhotoId();

    long getCount();
  }

  @Query("select c.photoId as photoId, count(c) as count from PhotoComment c "
      + "where c.photoId in :photoIds group by c.photoId")
  /** 사진마다 댓글 수. 목록에는 댓글 본문이 필요 없어서 GROUP BY로 개수만 센다. */
  List<PhotoCount> countByPhoto(Collection<UUID> photoIds);
}
