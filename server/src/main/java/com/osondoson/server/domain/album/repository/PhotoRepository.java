package com.osondoson.server.domain.album.repository;

import com.osondoson.server.domain.album.entity.Photo;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.domain.Limit;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface PhotoRepository extends JpaRepository<Photo, UUID> {

  /** id와 가족을 같이 조건에 넣어 다른 가족의 사진을 찾지 못하게 한다. */
  Optional<Photo> findByIdAndFamilyId(UUID id, UUID familyId);

  /** 이 가족의 사진 중 id 목록에 있는 것. 옮기기 전에 남의 사진이 섞였는지 개수로 확인할 때도 쓴다. */
  List<Photo> findAllByFamilyIdAndIdIn(UUID familyId, Collection<UUID> ids);

  /** 가족 사진 전부, 찍은 순서대로. 전체 내려받기가 쓴다. */
  List<Photo> findAllByFamilyIdOrderByTakenAtAsc(UUID familyId);

  /** 가족 사진 수(앨범 첫 화면의 "사진 1,234장"). */
  long countByFamilyId(UUID familyId);

  /**
   * 찍은 때 최신순 한 쪽. (taken_at, id)가 커서보다 작은 것만 읽어서, 같은 때에 찍은 사진이 많아도 빠지거나 겹치지 않는다.
   * 처음 쪽은 커서에 먼 미래와 가장 큰 UUID를 넣는다.
   */
  @Query(
      value = "SELECT * FROM photo "
          + "WHERE family_id = :familyId AND taken_at >= :from AND taken_at < :to "
          + "AND (taken_at, id) < (:cursorAt, :cursorId) "
          + "ORDER BY taken_at DESC, id DESC LIMIT :limit",
      nativeQuery = true)
  List<Photo> findPage(
      UUID familyId, Instant from, Instant to, Instant cursorAt, UUID cursorId, int limit);

  @Query(
      value = "SELECT * FROM photo "
          + "WHERE family_id = :familyId AND folder_id = :folderId AND taken_at >= :from AND taken_at < :to "
          + "AND (taken_at, id) < (:cursorAt, :cursorId) "
          + "ORDER BY taken_at DESC, id DESC LIMIT :limit",
      nativeQuery = true)
  /** findPage와 같고 폴더 하나만 본다. */
  List<Photo> findPageInFolder(
      UUID familyId, UUID folderId, Instant from, Instant to, Instant cursorAt, UUID cursorId, int limit);

  /** 기간 안에 찍은 사진, 최근 것부터 limit장. 1년 전 오늘에 쓴다. */
  List<Photo> findAllByFamilyIdAndTakenAtGreaterThanEqualAndTakenAtLessThanOrderByTakenAtDesc(
      UUID familyId, Instant from, Instant to, Limit limit);

  /** folderStats 결과 한 줄(폴더 id, 사진 수, 표지 사진의 media id). */
  interface FolderStat {
    UUID getFolderId();

    long getCount();

    UUID getCoverMediaId();
  }

  /** 폴더마다 사진 수와 가장 최근 사진(표지). */
  @Query(
      value = "SELECT c.folder_id AS folderId, c.count AS count, cover.media_id AS coverMediaId "
          + "FROM (SELECT folder_id, COUNT(*) AS count FROM photo "
          + "      WHERE family_id = :familyId AND folder_id IS NOT NULL GROUP BY folder_id) c "
          + "JOIN (SELECT DISTINCT ON (folder_id) folder_id, media_id FROM photo "
          + "      WHERE family_id = :familyId AND folder_id IS NOT NULL "
          + "      ORDER BY folder_id, taken_at DESC, id DESC) cover ON cover.folder_id = c.folder_id",
      nativeQuery = true)
  List<FolderStat> folderStats(UUID familyId);

  /** countByYear 결과 한 줄. */
  interface YearCount {
    int getYear();

    long getCount();
  }

  /** 가족 시간대 기준 연도별 사진 수, 최근 연도부터. */
  @Query(
      value = "SELECT CAST(EXTRACT(YEAR FROM taken_at AT TIME ZONE :zone) AS INTEGER) AS year, COUNT(*) AS count "
          + "FROM photo WHERE family_id = :familyId GROUP BY 1 ORDER BY 1 DESC",
      nativeQuery = true)
  List<YearCount> countByYear(UUID familyId, String zone);

  /** 여러 장을 한 폴더로 옮긴다. folderId가 null이면 폴더에서 뺀다. */
  @Modifying(flushAutomatically = true, clearAutomatically = true)
  @Query("update Photo p set p.folderId = :folderId where p.familyId = :familyId and p.id in :ids")
  int moveToFolder(UUID familyId, Collection<UUID> ids, UUID folderId);
}
