package com.osondoson.server.domain.album.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 사진 하트. 쓰기는 insertIfAbsent로만 하고 엔티티는 읽기용이다. */
@Entity
@Table(name = "photo_heart")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class PhotoHeart {

  @Id
  private UUID id;

  @Column(nullable = false)
  private UUID photoId;

  @Column(nullable = false)
  private UUID userId;

  @Column(nullable = false)
  private Instant createdAt;
}
