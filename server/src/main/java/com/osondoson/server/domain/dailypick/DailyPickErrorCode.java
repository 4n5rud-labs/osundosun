package com.osondoson.server.domain.dailypick;

import com.osondoson.server.global.error.ErrorCode;
import org.springframework.http.HttpStatus;

public enum DailyPickErrorCode implements ErrorCode {
  PICK_NOT_FOUND(HttpStatus.NOT_FOUND, "그날의 질문이 없습니다."),
  PICK_TARGET_INVALID(HttpStatus.BAD_REQUEST, "지금 가족 구성원 중에서 골라 주세요."),
  PICK_RESULT_LOCKED(HttpStatus.FORBIDDEN, "나도 고르면 결과를 볼 수 있습니다."),
  PICK_NO_QUESTIONS(HttpStatus.SERVICE_UNAVAILABLE, "준비된 질문이 없습니다. 잠시 뒤에 다시 열어 주세요.");

  private final HttpStatus status;
  private final String message;

  DailyPickErrorCode(HttpStatus status, String message) {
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
