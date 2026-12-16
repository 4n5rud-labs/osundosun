package com.osondoson.server.domain.anniversary;

import com.osondoson.server.global.error.ErrorCode;
import org.springframework.http.HttpStatus;

public enum AnniversaryErrorCode implements ErrorCode {
  ANNIVERSARY_NOT_FOUND(HttpStatus.NOT_FOUND, "기념일을 찾을 수 없습니다."),
  ANNIVERSARY_DATE_INVALID(HttpStatus.BAD_REQUEST, "없는 날짜입니다. 월과 일을 다시 확인해 주세요."),
  ANNIVERSARY_MEMBER_INVALID(HttpStatus.BAD_REQUEST, "누구의 기념일인지는 지금 가족 구성원 중에서 골라 주세요.");

  private final HttpStatus status;
  private final String message;

  AnniversaryErrorCode(HttpStatus status, String message) {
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
