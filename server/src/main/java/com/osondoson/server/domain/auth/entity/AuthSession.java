package com.osondoson.server.domain.auth.entity;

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

/**
 * 한 사용자의 한 기기 로그인. (userId, deviceId)마다 살아 있는 세션은 하나뿐이다.
 */
@Entity
@Table(name = "auth_session")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class AuthSession extends UuidEntity {

  @Column(nullable = false)
  private UUID userId;

  @Column(nullable = false, length = 100)
  private String deviceId;

  @Column(nullable = false)
  private Instant createdAt;

  @Column(nullable = false)
  private Instant lastUsedAt;

  private Instant revokedAt;

  @Enumerated(EnumType.STRING)
  @Column(length = 30)
  private SessionRevokeReason revokeReason;

  /** 로그인할 때 AuthService.startSession이 만든다. 같은 기기의 이전 세션은 그 전에 끊는다. */
  public static AuthSession start(UUID userId, String deviceId, Instant now) {
    AuthSession session = new AuthSession();
    session.userId = userId;
    session.deviceId = deviceId;
    session.createdAt = now;
    session.lastUsedAt = now;
    return session;
  }

  /** 토큰을 갱신할 때마다 기록한다. 가족 설정의 "마지막 접속"과는 별개다(그것은 device_report). */
  public void markUsed(Instant now) {
    this.lastUsedAt = now;
  }

  /** 세션을 끊는다. 행을 지우지 않고 이유와 시각을 남기는 이유: 탈취 의심(REFRESH_TOKEN_REUSE)을 나중에 추적하기 위해서다. */
  public void revoke(SessionRevokeReason reason, Instant now) {
    this.revokedAt = now;
    this.revokeReason = reason;
  }

  public boolean isRevoked() {
    return revokedAt != null;
  }

  /** 로그아웃 때 남의 리프레시 토큰으로 세션을 끊지 못하게 확인한다. */
  public boolean isOwnedBy(UUID userId) {
    return this.userId.equals(userId);
  }
}
