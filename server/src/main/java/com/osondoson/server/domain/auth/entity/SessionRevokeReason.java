package com.osondoson.server.domain.auth.entity;

/** 세션이 끊긴 이유. auth_session.revoke_reason에 문자열로 저장된다. */
public enum SessionRevokeReason {
  /** 사용자가 로그아웃했다. */
  LOGOUT,
  /** 같은 기기에서 다시 로그인해 새 세션으로 바뀌었다. */
  NEW_LOGIN,
  /** 이미 교체된 리프레시 토큰이 다시 쓰였다(탈취 의심). */
  REFRESH_TOKEN_REUSE,
  /** 탈퇴해서 모든 기기의 세션을 끊었다. */
  WITHDRAWN
}
