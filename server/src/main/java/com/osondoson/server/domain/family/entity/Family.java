package com.osondoson.server.domain.family.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * 가족 하나. 한 사용자가 여러 가족(본가, 처가)에 속할 수 있어서 구성원은 FamilyMember로 따로 둔다.
 */
@Entity
@Table(name = "family")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Family extends UuidEntity {

  public static final int NAME_MAX_LENGTH = 20;
  public static final String DEFAULT_TIMEZONE = "Asia/Seoul";

  @Column(nullable = false, length = NAME_MAX_LENGTH)
  private String name;

  /** 오늘의 한 명 자정, 걸음 수 하루 경계의 기준. */
  @Column(nullable = false, length = 40)
  private String timezone;

  @Column(nullable = false)
  private UUID createdBy;

  @Column(nullable = false)
  private Instant createdAt;

  @Column(nullable = false)
  private Instant updatedAt;

  /** 마지막 구성원이 나가면 채운다. */
  private Instant deletedAt;

  /** 새 가족. FamilyService.create가 만든다. */
  public static Family create(String name, UUID createdBy, Instant now) {
    Family family = new Family();
    family.name = name;
    family.timezone = DEFAULT_TIMEZONE;
    family.createdBy = createdBy;
    family.createdAt = now;
    family.updatedAt = now;
    return family;
  }

  public void rename(String name, Instant now) {
    this.name = name;
    this.updatedAt = now;
  }

  /** 마지막 구성원이 나갈 때 FamilyService.leave가 부른다. 줄은 남기고 지운 시각만 채운다(소프트 삭제). 사진 파일 정리는 따로 한다. */
  public void delete(Instant now) {
    this.deletedAt = now;
    this.updatedAt = now;
  }

  public boolean isDeleted() {
    return deletedAt != null;
  }
}
