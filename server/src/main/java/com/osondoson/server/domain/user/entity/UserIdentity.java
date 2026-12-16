package com.osondoson.server.domain.user.entity;

import com.osondoson.server.domain.auth.social.Provider;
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
 * 소셜 계정 하나(provider + subject)와 우리 사용자의 연결.
 * 이메일이 같아도 계정을 자동으로 합치지 않는다. 이메일은 참고용으로만 저장한다.
 */
@Entity
@Table(name = "user_identity")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class UserIdentity extends UuidEntity {

  @Column(nullable = false)
  private UUID userId;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 20)
  private Provider provider;

  @Column(nullable = false)
  private String subject;

  private String email;

  @Column(nullable = false)
  private Instant createdAt;

  @Column(nullable = false)
  private Instant lastLoginAt;

  /** 첫 로그인 때 AuthService가 사용자와 함께 만든다. */
  public static UserIdentity create(
      UUID userId, Provider provider, String subject, String email, Instant now) {
    UserIdentity identity = new UserIdentity();
    identity.userId = userId;
    identity.provider = provider;
    identity.subject = subject;
    identity.email = email;
    identity.createdAt = now;
    identity.lastLoginAt = now;
    return identity;
  }

  /** 로그인할 때마다 마지막 로그인 시각을 남긴다. 이메일은 제공자가 줄 때만 갱신한다(카카오는 동의 항목에 따라 안 줄 수 있다). */
  public void recordLogin(String email, Instant now) {
    if (email != null) {
      this.email = email;
    }
    this.lastLoginAt = now;
  }
}
