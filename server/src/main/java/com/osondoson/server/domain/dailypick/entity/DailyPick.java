package com.osondoson.server.domain.dailypick.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 가족마다 하루 한 줄. 넣기는 리포지토리의 ON CONFLICT 쿼리로만 해서 동시에 열어도 한 줄이다. 그래서 엔티티는 읽기 전용이다. */
@Entity
@Table(name = "daily_pick")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class DailyPick {

  @Id
  private UUID id;

  @Column(nullable = false)
  private UUID familyId;

  @Column(nullable = false)
  private LocalDate day;

  @Column(nullable = false)
  private UUID questionId;

  @Column(nullable = false)
  private Instant createdAt;
}
