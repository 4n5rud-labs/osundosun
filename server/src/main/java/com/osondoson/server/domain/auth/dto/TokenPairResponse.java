package com.osondoson.server.domain.auth.dto;

import com.osondoson.server.domain.auth.TokenPair;
import java.time.Instant;

/** POST /auth/refresh 응답. 두 토큰과 각각의 만료 시각. */
public record TokenPairResponse(
    String accessToken,
    Instant accessTokenExpiresAt,
    String refreshToken,
    Instant refreshTokenExpiresAt
) {

  /** 서비스 결과(TokenPair)를 응답으로 바꾼다. */
  public static TokenPairResponse from(TokenPair tokenPair) {
    return new TokenPairResponse(
        tokenPair.accessToken(),
        tokenPair.accessTokenExpiresAt(),
        tokenPair.refreshToken(),
        tokenPair.refreshTokenExpiresAt());
  }
}
