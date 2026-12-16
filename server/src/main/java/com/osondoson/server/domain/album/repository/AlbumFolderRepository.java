package com.osondoson.server.domain.album.repository;

import com.osondoson.server.domain.album.entity.AlbumFolder;
import com.osondoson.server.domain.album.entity.FolderKind;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface AlbumFolderRepository extends JpaRepository<AlbumFolder, UUID> {

  /** 가족 폴더 전부, 만든 순서대로. */
  List<AlbumFolder> findAllByFamilyIdOrderByCreatedAtAsc(UUID familyId);

  /** id와 가족을 같이 조건에 넣어 다른 가족의 폴더를 찾지 못하게 한다. */
  Optional<AlbumFolder> findByIdAndFamilyId(UUID id, UUID familyId);

  /** 가족의 버킷 폴더(가족마다 하나, 부분 유니크 인덱스). */
  Optional<AlbumFolder> findByFamilyIdAndKind(UUID familyId, FolderKind kind);

  /** 두 사람이 동시에 첫 해냈어요 사진을 올려도 버킷 폴더는 하나만 생긴다. */
  @Modifying(flushAutomatically = true)
  @Query(
      value = "INSERT INTO album_folder (id, family_id, name, kind, created_by, created_at) "
          + "VALUES (gen_random_uuid(), :familyId, :name, 'BUCKET', :userId, :now) "
          + "ON CONFLICT (family_id) WHERE kind = 'BUCKET' DO NOTHING",
      nativeQuery = true)
  void insertBucketFolderIfAbsent(UUID familyId, String name, UUID userId, Instant now);
}
