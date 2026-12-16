package com.osondoson.server.domain.legal;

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
 * 동의할 때마다 한 줄을 쌓는다(언제 어떤 버전에 동의했는지 남긴다).
 */
@Entity
@Table(name = "user_consent")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class UserConsent extends UuidEntity {

  @Column(nullable = false)
  private UUID userId;

  @Column(nullable = false, length = 20)
  private String termsVersion;

  @Column(nullable = false, length = 20)
  private String privacyVersion;

  @Column(nullable = false)
  private boolean ageConfirmed;

  @Column(nullable = false)
  private Instant agreedAt;

  /** 동의 한 줄. 만 14세 확인은 요청 검증에서 이미 true가 보장된다. */
  public static UserConsent agree(UUID userId, String termsVersion, String privacyVersion, Instant now) {
    UserConsent consent = new UserConsent();
    consent.userId = userId;
    consent.termsVersion = termsVersion;
    consent.privacyVersion = privacyVersion;
    consent.ageConfirmed = true;
    consent.agreedAt = now;
    return consent;
  }
}
