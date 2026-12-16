package com.osondoson.server.domain.auth.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/**
 * @param idToken  앱이 소셜 SDK에서 받은 OIDC ID 토큰
 * @param nonce    로그인 요청 때 앱이 넣은 nonce (선택). 보내면 ID 토큰의 nonce와 같아야 한다.
 * @param deviceId 앱 설치마다 고유한 값. 기기마다 세션이 하나씩 만들어진다.
 */
public record LoginRequest(
    @NotBlank(message = "idToken을 입력해 주세요.")
    String idToken,

    @Size(max = 255, message = "nonce는 255자 이하여야 합니다.")
    String nonce,

    @NotBlank(message = "deviceId를 입력해 주세요.")
    @Size(max = 100, message = "deviceId는 100자 이하여야 합니다.")
    String deviceId
) {
}
