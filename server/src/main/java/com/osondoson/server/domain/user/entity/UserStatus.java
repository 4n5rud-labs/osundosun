package com.osondoson.server.domain.user.entity;

/** 계정 상태. ONBOARDING: 로그인은 했지만 이름을 아직 안 정함. ACTIVE: 정상. DISABLED: 운영자가 막음(로그인과 API 모두 403). */
public enum UserStatus {
  ONBOARDING,
  ACTIVE,
  DISABLED,
  /** 탈퇴했다. 줄은 남기고(가족에게 남는 사진과 메모가 가리킨다) 이름과 개인 기록은 지운다. */
  WITHDRAWN
}
