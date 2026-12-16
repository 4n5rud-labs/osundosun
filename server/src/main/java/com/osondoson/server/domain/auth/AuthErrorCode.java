package com.osondoson.server.domain.auth;

import com.osondoson.server.global.error.ErrorCode;
import org.springframework.http.HttpStatus;

/**
 * 인증 관련 에러 코드. 앱의 분기 기준이다.
 * TOKEN_EXPIRED: 리프레시 후 원래 요청을 다시 보낸다. TOKEN_INVALID, REFRESH_TOKEN_INVALID: 로그인 화면으로 보낸다.
 * SOCIAL_PROVIDER_UNAVAILABLE: 우리 잘못이 아니라 구글이나 카카오 키 서버 문제라 503으로 구분한다.
 */
public enum AuthErrorCode implements ErrorCode {
  AUTH_REQUIRED(HttpStatus.UNAUTHORIZED, "로그인이 필요합니다."),
  TOKEN_EXPIRED(HttpStatus.UNAUTHORIZED, "액세스 토큰이 만료되었습니다. 토큰을 갱신해 주세요."),
  TOKEN_INVALID(HttpStatus.UNAUTHORIZED, "유효하지 않은 액세스 토큰입니다. 다시 로그인해 주세요."),
  SOCIAL_TOKEN_INVALID(HttpStatus.UNAUTHORIZED, "소셜 로그인 토큰을 확인할 수 없습니다. 다시 로그인해 주세요."),
  SOCIAL_PROVIDER_UNAVAILABLE(HttpStatus.SERVICE_UNAVAILABLE, "소셜 로그인 서버에 연결할 수 없습니다. 잠시 후 다시 시도해 주세요."),
  REFRESH_TOKEN_INVALID(HttpStatus.UNAUTHORIZED, "리프레시 토큰이 유효하지 않거나 만료되었습니다. 다시 로그인해 주세요."),
  PROVIDER_UNSUPPORTED(HttpStatus.BAD_REQUEST, "지원하지 않는 로그인 방식입니다."),
  ACCOUNT_DISABLED(HttpStatus.FORBIDDEN, "비활성화된 계정입니다.");

  private final HttpStatus status;
  private final String message;

  AuthErrorCode(HttpStatus status, String message) {
    this.status = status;
    this.message = message;
  }

  @Override
  public HttpStatus status() {
    return status;
  }

  @Override
  public String message() {
    return message;
  }
}
