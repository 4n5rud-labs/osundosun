package com.osondoson.server.global.security.jwt;

import com.nimbusds.jose.jwk.source.ImmutableSecret;
import com.nimbusds.jose.proc.SecurityContext;
import java.time.Clock;
import javax.crypto.SecretKey;
import javax.crypto.spec.SecretKeySpec;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtIssuerValidator;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.security.oauth2.jwt.NimbusJwtEncoder;

/**
 * 우리 서버가 발급하는 액세스 토큰(HS256)의 인코더/디코더.
 */
@Configuration
public class AccessTokenConfig {

  private static final String HMAC_SHA256 = "HmacSHA256";

  /**
   * AccessTokenIssuer가 쓰는 인코더. 대칭 키 하나로 서명한다.
   * RS256 대신 HS256을 고른 이유: 토큰을 발급하는 곳과 검증하는 곳이 이 서버 하나뿐이라 공개 키를 나눠 줄 필요가 없다.
   */
  @Bean
  public JwtEncoder jwtEncoder(JwtProperties jwtProperties) {
    return new NimbusJwtEncoder(new ImmutableSecret<SecurityContext>(secretKey(jwtProperties)));
  }

  /**
   * SecurityConfig가 쓰는 디코더. 서명, 만료(시계 오차 허용), 발급자를 검증한다.
   * Clock 빈을 넘기는 이유: 테스트에서 시간을 움직여 만료를 검증하기 위해서다.
   */
  @Bean
  public JwtDecoder jwtDecoder(JwtProperties jwtProperties, Clock clock) {
    NimbusJwtDecoder jwtDecoder = NimbusJwtDecoder.withSecretKey(secretKey(jwtProperties))
        .macAlgorithm(MacAlgorithm.HS256)
        .build();
    jwtDecoder.setJwtValidator(new DelegatingOAuth2TokenValidator<>(
        new AccessTokenTimestampValidator(jwtProperties.clockSkew(), clock),
        new JwtIssuerValidator(jwtProperties.issuer())));
    return jwtDecoder;
  }

  private SecretKey secretKey(JwtProperties jwtProperties) {
    return new SecretKeySpec(jwtProperties.secretBytes(), HMAC_SHA256);
  }
}
