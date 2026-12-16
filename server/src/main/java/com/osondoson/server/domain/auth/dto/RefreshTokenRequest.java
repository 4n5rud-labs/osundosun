package com.osondoson.server.domain.auth.dto;

import jakarta.validation.constraints.NotBlank;

/**
 * refresh와 logout이 같이 쓴다. 둘 다 리프레시 토큰 하나만 받는다.
 */
public record RefreshTokenRequest(
    @NotBlank(message = "refreshToken을 입력해 주세요.")
    String refreshToken
) {
}
