package com.osondoson.server.domain.status;

import com.osondoson.server.global.error.ErrorCode;
import org.springframework.http.HttpStatus;

public enum StatusErrorCode implements ErrorCode {
  STATUS_GROUP_DUPLICATE(HttpStatus.BAD_REQUEST, "같은 묶음에서는 상태를 하나만 고를 수 있습니다."),
  STATUS_TARGET_INVALID(HttpStatus.BAD_REQUEST, "하트와 답장은 다른 가족에게만 보낼 수 있습니다.");

  private final HttpStatus status;
  private final String message;

  StatusErrorCode(HttpStatus status, String message) {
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
