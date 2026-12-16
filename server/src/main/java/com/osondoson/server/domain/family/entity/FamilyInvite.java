package com.osondoson.server.domain.family.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.time.Duration;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * 초대 링크 한 건. 링크 끝의 token이 이 줄을 찾는 열쇠다.
 * 유효시간(24시간) 안에는 여러 사람이 같은 링크로 들어올 수 있고(가족 단톡방에 한 번 올리는 쓰임새),
 * 새 링크를 받으면 이전 링크는 무효가 된다.
 * 24시간으로 정한 이유: 링크는 단톡방에 올려 두고 각자 시간 날 때 누르므로 10분은 너무 짧고,
 * 반대로 며칠씩 살아 있으면 링크가 다른 곳으로 퍼졌을 때 막을 틈이 길어진다.
 */
@Entity
@Table(name = "family_invite")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class FamilyInvite extends UuidEntity {

  /** 16바이트 난수를 base64url(패딩 없음)로 쓴 길이. */
  public static final int TOKEN_LENGTH = 22;
  public static final Duration VALID_FOR = Duration.ofHours(24);

  @Column(nullable = false)
  private UUID familyId;

  @Column(nullable = false)
  private UUID createdBy;

  @Column(nullable = false, length = 43)
  private String token;

  @Column(nullable = false)
  private Instant createdAt;

  @Column(nullable = false)
  private Instant expiresAt;

  /** 새 링크를 받았거나 가족이 지워져 무효가 된 시각. */
  private Instant revokedAt;

  /** 새 초대 링크. 유효시간은 24시간이다. token은 FamilyInviteService.newToken이 만든다. */
  public static FamilyInvite issue(UUID familyId, UUID createdBy, String token, Instant now) {
    FamilyInvite invite = new FamilyInvite();
    invite.familyId = familyId;
    invite.createdBy = createdBy;
    invite.token = token;
    invite.createdAt = now;
    invite.expiresAt = now.plus(VALID_FOR);
    return invite;
  }

  /** 새 링크를 받았거나 가족이 지워져 이 링크를 무효로 만든다. */
  public void revoke(Instant now) {
    this.revokedAt = now;
  }

  /** 무효가 아니고 만료 전이면 쓸 수 있다. */
  public boolean isUsable(Instant now) {
    if (revokedAt != null) {
      return false;
    }
    return now.isBefore(expiresAt);
  }
}
