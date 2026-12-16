package com.osondoson.server.domain.album.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 버킷 해냈어요 사진. 사진 자체는 앨범의 버킷리스트 폴더에 들어가고, 여기는 버킷과 잇기만 한다. */
@Entity
@Table(name = "bucket_photo")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class BucketPhoto extends UuidEntity {

  @Column(nullable = false)
  private UUID bucketItemId;

  @Column(nullable = false)
  private UUID photoId;

  @Column(nullable = false)
  private short sortOrder;

  /** 버킷과 사진 연결 한 줄. */
  public static BucketPhoto of(UUID bucketItemId, UUID photoId, int sortOrder) {
    BucketPhoto link = new BucketPhoto();
    link.bucketItemId = bucketItemId;
    link.photoId = photoId;
    link.sortOrder = (short) sortOrder;
    return link;
  }
}
