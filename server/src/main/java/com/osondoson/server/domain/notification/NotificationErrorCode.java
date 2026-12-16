package com.osondoson.server.domain.notification;

import com.osondoson.server.global.error.ErrorCode;
import org.springframework.http.HttpStatus;

/** 알림 도메인 에러 코드. */
public enum NotificationErrorCode implements ErrorCode {
  NOTIFICATION_CURSOR_INVALID(HttpStatus.BAD_REQUEST, "알림을 이어서 불러오지 못했습니다. 처음부터 다시 불러와 주세요.");

  private final HttpStatus status;
  private final String message;

  NotificationErrorCode(HttpStatus status, String message) {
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
