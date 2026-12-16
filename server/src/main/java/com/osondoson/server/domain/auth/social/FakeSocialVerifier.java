package com.osondoson.server.domain.auth.social;

import com.osondoson.server.domain.auth.AuthErrorCode;
import com.osondoson.server.global.error.CustomException;
import jakarta.annotation.PostConstruct;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Component;

/**
 * local 프로필 전용. 실제 키 없이 Postman으로 로그인해 볼 수 있게
 * "dev:아무값" 형태의 idToken을 subject "아무값"인 소셜 계정으로 받아준다.
 */
@Slf4j
@Component
@Profile("local")
public class FakeSocialVerifier {

  private static final String FAKE_TOKEN_PREFIX = "dev:";

  @PostConstruct
  void warnEnabled() {
    log.warn("FakeSocialVerifier is enabled: id tokens starting with '{}' are accepted without verification", FAKE_TOKEN_PREFIX);
  }

  /** "dev:"로 시작하는 토큰만 가짜 검증으로 받는다. 나머지는 실제 OIDC 검증으로 넘어간다. */
  public boolean supports(String idToken) {
    return idToken.startsWith(FAKE_TOKEN_PREFIX);
  }

  /** "dev:" 뒤의 값을 소셜 subject로 쓴다. 같은 값으로 다시 로그인하면 같은 계정이 된다. */
  public SocialIdentity verify(Provider provider, String idToken) {
    String subject = idToken.substring(FAKE_TOKEN_PREFIX.length());
    if (subject.isBlank()) {
      throw new CustomException(AuthErrorCode.SOCIAL_TOKEN_INVALID);
    }
    return new SocialIdentity(provider, subject, null);
  }
}
