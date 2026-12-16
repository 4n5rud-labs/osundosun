package com.osondoson.server.domain.anniversary.entity;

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

/** 기념일. 음력이면 month, day는 음력이다. 양력 날짜는 해마다 AnniversaryService가 계산한다. */
@Entity
@Table(name = "anniversary")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Anniversary extends UuidEntity {

  public static final int TITLE_MAX_LENGTH = 30;

  @Column(nullable = false)
  private UUID familyId;

  @Column(nullable = false, length = TITLE_MAX_LENGTH)
  private String title;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 10)
  private AnniversaryKind kind;

  @Column(nullable = false)
  private short month;

  @Column(nullable = false)
  private short day;

  @Column(nullable = false)
  private boolean lunar;

  /** 결혼기념일처럼 "몇 주년"을 셀 때의 첫해. */
  private Integer startYear;

  @Column(nullable = false)
  private UUID createdBy;

  @Column(nullable = false)
  private Instant createdAt;

  @Column(nullable = false)
  private Instant updatedAt;

  /** 빈 기념일. 내용은 서비스가 update로 채운다. */
  public static Anniversary create(UUID familyId, UUID userId, Instant now) {
    Anniversary anniversary = new Anniversary();
    anniversary.familyId = familyId;
    anniversary.createdBy = userId;
    anniversary.createdAt = now;
    return anniversary;
  }

  /** 내용을 바꾼다. 월과 일은 smallint 칸이라 short로 넣는다. */
  public void update(
      String title, AnniversaryKind kind, int month, int day, boolean lunar, Integer startYear, Instant now) {
    this.title = title;
    this.kind = kind;
    this.month = (short) month;
    this.day = (short) day;
    this.lunar = lunar;
    this.startYear = startYear;
    this.updatedAt = now;
  }
}
