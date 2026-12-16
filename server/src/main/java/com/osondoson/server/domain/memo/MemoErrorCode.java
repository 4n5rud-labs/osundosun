package com.osondoson.server.domain.memo;

import com.osondoson.server.global.error.ErrorCode;
import org.springframework.http.HttpStatus;

public enum MemoErrorCode implements ErrorCode {
  /** 볼 사람에 내가 없는 메모도 같은 코드다. 그런 메모가 있다는 것도 알려 주지 않는다. */
  MEMO_NOT_FOUND(HttpStatus.NOT_FOUND, "메모를 찾을 수 없습니다."),
  MEMO_AUDIENCE_INVALID(HttpStatus.BAD_REQUEST, "볼 사람은 지금 가족 구성원 중에서 골라 주세요.");

  private final HttpStatus status;
  private final String message;

  MemoErrorCode(HttpStatus status, String message) {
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
