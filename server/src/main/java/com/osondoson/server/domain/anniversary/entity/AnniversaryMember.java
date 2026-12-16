package com.osondoson.server.domain.anniversary.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 기념일의 주인공 한 명(생일이면 그 사람, 결혼기념일이면 두 사람). 줄이 없으면 구성원이 아닌 사람의 날이다(기일 등). */
@Entity
@Table(name = "anniversary_member")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class AnniversaryMember extends UuidEntity {

  @Column(nullable = false)
  private UUID anniversaryId;

  @Column(nullable = false)
  private UUID userId;

  /** 주인공 한 줄. */
  public static AnniversaryMember of(UUID anniversaryId, UUID userId) {
    AnniversaryMember member = new AnniversaryMember();
    member.anniversaryId = anniversaryId;
    member.userId = userId;
    return member;
  }
}
