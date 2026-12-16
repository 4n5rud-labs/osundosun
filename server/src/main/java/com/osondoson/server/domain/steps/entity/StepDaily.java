package com.osondoson.server.domain.steps.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 한 사람의 하루 걸음 수. 넣기와 고치기는 리포지토리의 upsert 쿼리로만 한다. */
@Entity
@Table(name = "step_daily")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class StepDaily extends UuidEntity {

  @Column(nullable = false)
  private UUID userId;

  @Column(nullable = false)
  private LocalDate day;

  @Column(nullable = false)
  private int steps;

  @Column(nullable = false)
  private Instant updatedAt;
}
