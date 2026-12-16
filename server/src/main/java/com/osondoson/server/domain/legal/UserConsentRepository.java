package com.osondoson.server.domain.legal;

import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface UserConsentRepository extends JpaRepository<UserConsent, UUID> {

  /** 이 버전 조합에 동의한 적이 있는지. */
  boolean existsByUserIdAndTermsVersionAndPrivacyVersion(UUID userId, String termsVersion, String privacyVersion);
}
