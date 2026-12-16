package com.osondoson.server.domain.steps;

import com.osondoson.server.global.error.ErrorCode;
import org.springframework.http.HttpStatus;

public enum StepsErrorCode implements ErrorCode {
  STEP_DAY_INVALID(HttpStatus.BAD_REQUEST, "걸음 수는 오늘부터 7일 전까지만 보낼 수 있습니다.");

  private final HttpStatus status;
  private final String message;

  StepsErrorCode(HttpStatus status, String message) {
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
