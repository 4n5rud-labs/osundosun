package com.osondoson.server.domain.legal;

import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotBlank;

/**
 * 앱이 보여 준 약관 버전을 그대로 돌려보낸다. 그사이 약관이 바뀌었으면 409로 다시 보여 주게 한다.
 */
public record ConsentRequest(
    @NotBlank String termsVersion,
    @NotBlank String privacyVersion,
    @AssertTrue(message = "만 14세 이상만 가입할 수 있어요.") boolean ageConfirmed
) {
}
