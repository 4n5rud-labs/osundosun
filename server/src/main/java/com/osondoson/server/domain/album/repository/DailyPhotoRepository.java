package com.osondoson.server.domain.album.repository;

import com.osondoson.server.domain.album.entity.DailyPhoto;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface DailyPhotoRepository extends JpaRepository<DailyPhoto, UUID> {

  /** 그날 가족이 고른 오늘의 한 장들. */
  List<DailyPhoto> findAllByFamilyIdAndDay(UUID familyId, LocalDate day);

  /** 기간의 오늘의 한 장, 최근 날부터. 모아 보기 화면이 쓴다. */
  List<DailyPhoto> findAllByFamilyIdAndDayBetweenOrderByDayDesc(UUID familyId, LocalDate from, LocalDate to);

  @Modifying(flushAutomatically = true, clearAutomatically = true)
  @Query(
      value = "INSERT INTO daily_photo (id, family_id, user_id, day, photo_id) "
          + "VALUES (gen_random_uuid(), :familyId, :userId, :day, :photoId) "
          + "ON CONFLICT (family_id, user_id, day) DO UPDATE SET photo_id = EXCLUDED.photo_id",
      nativeQuery = true)
  /** 오늘의 한 장을 고르거나 바꾼다. 사람마다 하루 한 장이라 (가족, 사람, 날)이 겹치면 사진만 바꾼다. */
  void upsert(UUID familyId, UUID userId, LocalDate day, UUID photoId);

  /** 오늘 고른 한 장을 취소한다. */
  @Modifying
  @Query("delete from DailyPhoto d where d.familyId = :familyId and d.userId = :userId and d.day = :day")
  void deleteMine(UUID familyId, UUID userId, LocalDate day);
}
