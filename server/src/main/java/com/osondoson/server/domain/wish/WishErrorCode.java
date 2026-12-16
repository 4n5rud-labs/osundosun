package com.osondoson.server.domain.wish;

import com.osondoson.server.global.error.ErrorCode;
import org.springframework.http.HttpStatus;

/** 위시리스트 에러 코드. */
public enum WishErrorCode implements ErrorCode {
  WISH_NOT_FOUND(HttpStatus.NOT_FOUND, "위시리스트에서 찾을 수 없습니다."),
  NOT_WISH_OWNER(HttpStatus.FORBIDDEN, "내가 올린 것만 고치거나 지울 수 있습니다.");

  private final HttpStatus status;
  private final String message;

  WishErrorCode(HttpStatus status, String message) {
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
