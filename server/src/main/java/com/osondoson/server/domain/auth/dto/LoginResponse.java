package com.osondoson.server.domain.auth.dto;

import com.osondoson.server.domain.auth.TokenPair;
import java.time.Instant;

/**
 * @param isNewUser 이번 로그인으로 계정이 새로 만들어졌으면 true.
 *                  온보딩 완료 여부는 GET /api/v1/me 의 status(ONBOARDING/ACTIVE)로 판단한다.
 */
public record LoginResponse(
    String accessToken,
    Instant accessTokenExpiresAt,
    String refreshToken,
    Instant refreshTokenExpiresAt,
    boolean isNewUser
) {

  /** 서비스 결과(TokenPair)를 응답으로 바꾼다. */
  public static LoginResponse of(TokenPair tokenPair, boolean isNewUser) {
    return new LoginResponse(
        tokenPair.accessToken(),
        tokenPair.accessTokenExpiresAt(),
        tokenPair.refreshToken(),
        tokenPair.refreshTokenExpiresAt(),
        isNewUser);
  }
}
