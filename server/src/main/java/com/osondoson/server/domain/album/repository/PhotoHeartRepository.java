package com.osondoson.server.domain.album.repository;

import com.osondoson.server.domain.album.entity.PhotoHeart;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface PhotoHeartRepository extends JpaRepository<PhotoHeart, UUID> {

  /** 여러 사진의 하트를 한 번에, 누른 순서대로. */
  List<PhotoHeart> findAllByPhotoIdInOrderByCreatedAtAsc(Collection<UUID> photoIds);

  @Modifying(flushAutomatically = true)
  @Query(
      value = "INSERT INTO photo_heart (id, photo_id, user_id, created_at) "
          + "VALUES (gen_random_uuid(), :photoId, :userId, :now) "
          + "ON CONFLICT (photo_id, user_id) DO NOTHING",
      nativeQuery = true)
  /** 하트를 누른다. 이미 눌렀으면 아무 일도 하지 않는다(빠르게 두 번 눌러도 유니크 위반 없음). */
  void insertIfAbsent(UUID photoId, UUID userId, Instant now);

  /** 내 하트를 뺀다. */
  @Modifying
  @Query("delete from PhotoHeart h where h.photoId = :photoId and h.userId = :userId")
  void deleteMine(UUID photoId, UUID userId);
}
