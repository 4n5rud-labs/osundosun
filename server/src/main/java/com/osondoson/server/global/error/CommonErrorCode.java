package com.osondoson.server.global.error;

import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;

/**
 * 도메인에 속하지 않는 공통 에러 코드.
 * 도메인별 에러는 각 도메인의 *ErrorCode enum(PollErrorCode 등)에 두고, 여기에는 입력 검증 실패, 권한 없음처럼 어디서나 나는 것만 둔다.
 * GlobalExceptionHandler가 이 enum의 name()을 ProblemDetail의 code 속성으로 내려 주고, 앱은 그 code로 분기한다.
 */
public enum CommonErrorCode implements ErrorCode {
  INVALID_INPUT(HttpStatus.BAD_REQUEST, "요청 값이 올바르지 않습니다."),
  ACCESS_DENIED(HttpStatus.FORBIDDEN, "접근 권한이 없습니다."),
  NOT_FOUND(HttpStatus.NOT_FOUND, "요청한 리소스를 찾을 수 없습니다."),
  METHOD_NOT_ALLOWED(HttpStatus.METHOD_NOT_ALLOWED, "지원하지 않는 HTTP 메서드입니다."),
  UNSUPPORTED_MEDIA_TYPE(HttpStatus.UNSUPPORTED_MEDIA_TYPE, "지원하지 않는 Content-Type입니다."),
  /** 같은 요청이 거의 동시에 두 번 와서 유니크 제약에 걸렸을 때. 앱은 이 코드를 받으면 화면을 다시 읽는다. */
  CONFLICT(HttpStatus.CONFLICT, "요청이 겹쳤습니다. 화면을 새로 고쳐 확인해 주세요."),
  TOO_MANY_REQUESTS(HttpStatus.TOO_MANY_REQUESTS, "요청이 너무 많습니다. 잠시 뒤 다시 시도해 주세요."),
  INTERNAL_ERROR(HttpStatus.INTERNAL_SERVER_ERROR, "서버 내부 오류가 발생했습니다.");

  private final HttpStatus status;
  private final String message;

  CommonErrorCode(HttpStatus status, String message) {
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

  /**
   * Spring MVC가 직접 던지는 예외(깨진 JSON, 없는 경로 등)에는 ErrorCode가 없어서 상태 코드로 고른다.
   * GlobalExceptionHandler.handleExceptionInternal에서 부른다.
   * 같은 상태 코드가 없으면 4xx는 INVALID_INPUT, 나머지는 INTERNAL_ERROR를 돌려준다. 앱이 code 없는 응답을 받지 않게 하려는 것이다.
   */
  public static CommonErrorCode fromStatus(HttpStatusCode statusCode) {
    for (CommonErrorCode errorCode : values()) {
      if (errorCode.status.value() == statusCode.value()) {
        return errorCode;
      }
    }
    if (statusCode.is4xxClientError()) {
      return INVALID_INPUT;
    }
    return INTERNAL_ERROR;
  }
}
