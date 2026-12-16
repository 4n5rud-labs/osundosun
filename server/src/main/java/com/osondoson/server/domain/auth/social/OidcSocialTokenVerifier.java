package com.osondoson.server.domain.auth.social;

import com.osondoson.server.domain.auth.AuthErrorCode;
import com.osondoson.server.global.error.CustomException;
import java.util.List;
import lombok.extern.slf4j.Slf4j;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2TokenValidator;
import org.springframework.security.oauth2.jwt.BadJwtException;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtClaimNames;
import org.springframework.security.oauth2.jwt.JwtClaimValidator;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtException;
import org.springframework.security.oauth2.jwt.JwtTimestampValidator;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;

/**
 * Google, Kakao처럼 OIDC ID 토큰을 주는 제공자를 공통으로 검증한다.
 * 서명(JWKS), iss, aud, exp, nonce를 확인한다.
 */
@Slf4j
public class OidcSocialTokenVerifier implements SocialTokenVerifier {

  private static final String NONCE_CLAIM = "nonce";
  private static final String EMAIL_CLAIM = "email";

  private final Provider provider;
  private final JwtDecoder jwtDecoder;

  public OidcSocialTokenVerifier(Provider provider, JwtDecoder jwtDecoder) {
    this.provider = provider;
    this.jwtDecoder = jwtDecoder;
  }

  /**
   * JWKS 키는 첫 검증 요청 때 내려받는다. 그래서 키 서버에 연결이 안 돼도 서버는 뜬다.
   */
  public static OidcSocialTokenVerifier fromJwksUri(
      Provider provider, String jwksUri, List<String> issuers, List<String> audiences) {
    NimbusJwtDecoder jwtDecoder = NimbusJwtDecoder.withJwkSetUri(jwksUri).build();
    jwtDecoder.setJwtValidator(createValidator(issuers, audiences));
    return new OidcSocialTokenVerifier(provider, jwtDecoder);
  }

  /**
   * exp, iss, aud 검증기를 묶는다. 테스트(OidcSocialTokenVerifierTest)에서도 같은 검증기를 쓰려고 public으로 열었다.
   * iss는 목록 중 하나와 같으면 통과한다. 구글은 https://accounts.google.com과 accounts.google.com 두 값을 쓰기 때문이다.
   */
  public static OAuth2TokenValidator<Jwt> createValidator(
      List<String> issuers, List<String> audiences) {
    OAuth2TokenValidator<Jwt> timestampValidator = new JwtTimestampValidator();
    OAuth2TokenValidator<Jwt> issuerValidator =
        new JwtClaimValidator<String>(JwtClaimNames.ISS, issuers::contains);
    OAuth2TokenValidator<Jwt> audienceValidator =
        new JwtClaimValidator<List<String>>(JwtClaimNames.AUD, tokenAudiences -> containsAny(tokenAudiences, audiences));
    return new DelegatingOAuth2TokenValidator<>(timestampValidator, issuerValidator, audienceValidator);
  }

  @Override
  public Provider provider() {
    return provider;
  }

  /** 토큰을 검증하고 subject와 email을 돌려준다. nonce는 앱이 로그인 시작 때 만든 값으로, 다른 앱에서 받은 토큰을 재사용하는 공격을 막는다. */
  @Override
  public SocialIdentity verify(String idToken, String nonce) {
    Jwt jwt = decode(idToken);
    if (nonce != null && !nonce.equals(jwt.getClaimAsString(NONCE_CLAIM))) {
      log.info("{} id token nonce mismatch", provider);
      throw new CustomException(AuthErrorCode.SOCIAL_TOKEN_INVALID);
    }
    return new SocialIdentity(provider, jwt.getSubject(), jwt.getClaimAsString(EMAIL_CLAIM));
  }

  private Jwt decode(String idToken) {
    try {
      return jwtDecoder.decode(idToken);
    } catch (BadJwtException exception) {
      // 서명, 만료, iss, aud 등 토큰 자체의 문제
      log.info("{} id token rejected: {}", provider, exception.getMessage());
      throw new CustomException(AuthErrorCode.SOCIAL_TOKEN_INVALID);
    } catch (JwtException exception) {
      // BadJwtException이 아닌 JwtException은 JWKS 키를 못 받아온 경우 같은 서버 쪽 문제
      log.warn("{} id token could not be verified", provider, exception);
      throw new CustomException(AuthErrorCode.SOCIAL_PROVIDER_UNAVAILABLE);
    }
  }

  /** aud 중 하나라도 우리 클라이언트 ID면 통과. 안드로이드와 iOS 클라이언트 ID가 다르므로 목록으로 받는다. */
  private static boolean containsAny(List<String> tokenAudiences, List<String> allowedAudiences) {
    if (tokenAudiences == null) {
      return false;
    }
    for (String tokenAudience : tokenAudiences) {
      if (allowedAudiences.contains(tokenAudience)) {
        return true;
      }
    }
    return false;
  }
}
