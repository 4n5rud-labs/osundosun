package com.osondoson.server.domain.auth.social;

/**
 * 검증이 끝난 소셜 ID 토큰에서 꺼낸 정보. email은 제공자가 주지 않으면 null이다.
 */
public record SocialIdentity(Provider provider, String subject, String email) {
}
