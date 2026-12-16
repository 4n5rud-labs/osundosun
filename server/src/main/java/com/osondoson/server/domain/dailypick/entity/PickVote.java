package com.osondoson.server.domain.dailypick.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 한 사람이 그날 고른 한 명. 넣기와 바꾸기는 upsert 쿼리로만 하므로 엔티티는 읽기 전용이고 id도 DB가 만든다(UuidEntity를 쓰지 않는 이유). */
@Entity
@Table(name = "pick_vote")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class PickVote {

  public static final int REASON_MAX_LENGTH = 100;

  @Id
  private UUID id;

  @Column(nullable = false)
  private UUID dailyPickId;

  @Column(nullable = false)
  private UUID voterId;

  @Column(nullable = false)
  private UUID targetId;

  @Column(length = REASON_MAX_LENGTH)
  private String reason;

  @Column(nullable = false)
  private Instant createdAt;
}
