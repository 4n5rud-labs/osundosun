package com.osondoson.server.domain.auth;

import java.time.Instant;

/** 액세스 토큰과 리프레시 토큰, 각각의 만료 시각. 서비스 계층의 결과 값이고, 컨트롤러에서 TokenPairResponse나 LoginResponse로 바꾼다. */
public record TokenPair(
    String accessToken,
    Instant accessTokenExpiresAt,
    String refreshToken,
    Instant refreshTokenExpiresAt
) {
}
