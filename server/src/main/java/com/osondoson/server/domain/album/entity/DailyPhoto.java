package com.osondoson.server.domain.album.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.LocalDate;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 오늘의 한 장. 사람마다 하루 한 장. 쓰기는 upsert 쿼리로만 하고 엔티티는 읽기용이다(그래서 UuidEntity를 쓰지 않는다). */
@Entity
@Table(name = "daily_photo")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class DailyPhoto {

  @Id
  private UUID id;

  @Column(nullable = false)
  private UUID familyId;

  @Column(nullable = false)
  private UUID userId;

  @Column(nullable = false)
  private LocalDate day;

  @Column(nullable = false)
  private UUID photoId;
}
