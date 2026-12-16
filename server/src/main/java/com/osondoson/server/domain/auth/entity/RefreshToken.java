package com.osondoson.server.domain.auth.entity;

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
 * 리프레시 토큰 원문은 저장하지 않고 SHA-256 해시만 저장한다.
 * 한 번 쓰면 교체(rotate)되고, replacedBy로 다음 토큰을 가리킨다.
 */
@Entity
@Table(name = "refresh_token")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class RefreshToken extends UuidEntity {

  @Column(nullable = false)
  private UUID sessionId;

  @Column(nullable = false, unique = true)
  private byte[] tokenHash;

  @Column(nullable = false)
  private Instant issuedAt;

  @Column(nullable = false)
  private Instant expiresAt;

  private Instant rotatedAt;

  private UUID replacedBy;

  /** 새 리프레시 토큰. 만료는 발급 시각부터 계산하므로, 쓸 때마다 교체되는 구조에서는 "마지막 사용부터 90일"이 된다. */
  public static RefreshToken issue(UUID sessionId, byte[] tokenHash, Instant now, Duration timeToLive) {
    RefreshToken refreshToken = new RefreshToken();
    refreshToken.sessionId = sessionId;
    refreshToken.tokenHash = tokenHash;
    refreshToken.issuedAt = now;
    refreshToken.expiresAt = now.plus(timeToLive);
    return refreshToken;
  }

  /** 이 토큰을 다 쓴 것으로 표시하고 다음 토큰을 가리킨다. 행을 지우지 않아야 재사용(탈취)을 알아챌 수 있다. */
  public void rotate(UUID replacementTokenId, Instant now) {
    this.rotatedAt = now;
    this.replacedBy = replacementTokenId;
  }

  public boolean isRotated() {
    return rotatedAt != null;
  }

  public boolean isExpired(Instant now) {
    return !now.isBefore(expiresAt);
  }

  /** 교체된 지 gracePeriod 안인지. 응답을 못 받은 앱의 재시도를 허용할지 판단할 때 쓴다. */
  public boolean isRotatedWithin(Duration gracePeriod, Instant now) {
    return isRotated() && !now.isAfter(rotatedAt.plus(gracePeriod));
  }
}
