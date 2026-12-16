package com.osondoson.server.global.security.jwt;

import java.time.Instant;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.JwsHeader;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
public class AccessTokenIssuer {

  private final JwtEncoder jwtEncoder;
  private final JwtProperties jwtProperties;

  /**
   * 액세스 토큰을 발급한다. AuthService(로그인)와 RefreshTokenService(갱신)가 부른다.
   * 돌려주는 AccessToken에는 토큰 문자열과 만료 시각이 있고, 앱은 만료 시각을 보고 미리 갱신할 수 있다.
   * claim은 sub(사용자 ID)만 넣는다. 이름이나 가족 정보는 바뀔 수 있어서 토큰에 넣으면 최대 15분 동안 옛 값이 남는다.
   */
  public AccessToken issue(UUID userId, Instant now) {
    Instant expiresAt = now.plus(jwtProperties.accessTokenTtl());
    JwtClaimsSet claims = JwtClaimsSet.builder()
        .issuer(jwtProperties.issuer())
        .subject(userId.toString())
        .issuedAt(now)
        .expiresAt(expiresAt)
        .build();
    JwsHeader header = JwsHeader.with(MacAlgorithm.HS256).build();
    String tokenValue = jwtEncoder.encode(JwtEncoderParameters.from(header, claims)).getTokenValue();
    return new AccessToken(tokenValue, expiresAt);
  }

  /** 발급한 토큰 문자열과 만료 시각. */
  public record AccessToken(String value, Instant expiresAt) {
  }
}
