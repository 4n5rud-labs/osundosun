package com.osondoson.server.domain.legal;

import com.osondoson.server.global.error.ErrorCode;
import org.springframework.http.HttpStatus;

/** 약관 도메인 에러 코드. */
public enum LegalErrorCode implements ErrorCode {
  DOCUMENT_NOT_FOUND(HttpStatus.NOT_FOUND, "없는 약관입니다."),
  VERSION_OUTDATED(HttpStatus.CONFLICT, "약관이 바뀌었어요. 새 약관을 다시 확인해 주세요.");

  private final HttpStatus status;
  private final String message;

  LegalErrorCode(HttpStatus status, String message) {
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
