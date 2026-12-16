package com.osondoson.server.domain.album.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 앨범 폴더. NORMAL은 가족이 만든 폴더, BUCKET은 버킷 해냈어요 사진이 모이는 폴더(가족마다 하나). */
@Entity
@Table(name = "album_folder")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class AlbumFolder extends UuidEntity {

  public static final int NAME_MAX_LENGTH = 20;
  public static final String BUCKET_FOLDER_NAME = "버킷리스트";

  @Column(nullable = false)
  private UUID familyId;

  @Column(nullable = false, length = NAME_MAX_LENGTH)
  private String name;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 10)
  private FolderKind kind;

  @Column(nullable = false)
  private UUID createdBy;

  @Column(nullable = false)
  private Instant createdAt;

  /** 가족이 만든 보통 폴더. 버킷 폴더는 리포지토리의 insertBucketFolderIfAbsent로만 만든다. */
  public static AlbumFolder normal(UUID familyId, UUID userId, String name, Instant now) {
    AlbumFolder folder = new AlbumFolder();
    folder.familyId = familyId;
    folder.name = name;
    folder.kind = FolderKind.NORMAL;
    folder.createdBy = userId;
    folder.createdAt = now;
    return folder;
  }

  /** 이름을 바꾼다. 버킷 폴더인지는 서비스가 먼저 확인한다. */
  public void rename(String name) {
    this.name = name;
  }

  /** 버킷 폴더인지. 이름 바꾸기와 지우기를 막는 데 쓴다. */
  public boolean isBucket() {
    return kind == FolderKind.BUCKET;
  }
}
