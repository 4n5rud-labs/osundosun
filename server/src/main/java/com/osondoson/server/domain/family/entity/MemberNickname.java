package com.osondoson.server.domain.family.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * 보는 사람마다 다른 호칭. 같은 사람이 아빠에게는 "여보", 자식에게는 "엄마"로 보인다.
 * 두 사람이 모두 그 가족의 구성원인지는 저장하기 전에 서비스에서 확인한다.
 */
@Entity
@Table(
    name = "member_nickname",
    uniqueConstraints =
        @UniqueConstraint(columnNames = {"family_id", "viewer_id", "target_id"}))
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class MemberNickname extends UuidEntity {

  public static final int NICKNAME_MAX_LENGTH = 10;

  @Column(nullable = false)
  private UUID familyId;

  /** 부르는 사람. */
  @Column(nullable = false)
  private UUID viewerId;

  /** 불리는 사람. */
  @Column(nullable = false)
  private UUID targetId;

  @Column(nullable = false, length = NICKNAME_MAX_LENGTH)
  private String nickname;

  @Column(nullable = false)
  private Instant updatedAt;

  public static MemberNickname create(
      UUID familyId, UUID viewerId, UUID targetId, String nickname, Instant now) {
    if (viewerId.equals(targetId)) {
      throw new IllegalArgumentException("자기 자신에게는 호칭을 붙이지 않는다");
    }
    MemberNickname value = new MemberNickname();
    value.familyId = familyId;
    value.viewerId = viewerId;
    value.targetId = targetId;
    value.nickname = nickname;
    value.updatedAt = now;
    return value;
  }

  /** 호칭을 바꾼다. */
  public void change(String nickname, Instant now) {
    this.nickname = nickname;
    this.updatedAt = now;
  }
}
