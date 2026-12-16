package com.osondoson.server.domain.auth.social;

import com.osondoson.server.domain.auth.AuthErrorCode;
import com.osondoson.server.global.error.CustomException;

/** 소셜 로그인 제공자. DB(user_identity.provider)에는 이 이름이 문자열로 저장된다. APPLE은 iOS 배포 때 쓰려고 미리 둔 값이다. */
public enum Provider {
  GOOGLE,
  KAKAO,
  APPLE;

  /**
   * URL 경로의 소문자 값(google, kakao)을 Provider로 바꾼다.
   */
  public static Provider fromPathValue(String value) {
    for (Provider provider : values()) {
      if (provider.name().equalsIgnoreCase(value)) {
        return provider;
      }
    }
    throw new CustomException(AuthErrorCode.PROVIDER_UNSUPPORTED);
  }
}
