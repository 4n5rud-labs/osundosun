package com.osondoson.server.domain.poll;

import com.osondoson.server.global.error.ErrorCode;
import org.springframework.http.HttpStatus;

/** 투표 에러 코드. POLL_CLOSED는 409라 앱이 화면을 새로 불러 끝난 투표로 바꿔 보여 준다. */
public enum PollErrorCode implements ErrorCode {
  POLL_NOT_FOUND(HttpStatus.NOT_FOUND, "투표를 찾을 수 없습니다."),
  NOT_POLL_CREATOR(HttpStatus.FORBIDDEN, "투표를 만든 사람만 할 수 있습니다."),
  POLL_CLOSED(HttpStatus.CONFLICT, "이미 끝난 투표입니다."),
  POLL_DEADLINE_INVALID(HttpStatus.BAD_REQUEST, "마감은 지금보다 뒤로 골라 주세요."),
  POLL_OPTION_NOT_FOUND(HttpStatus.BAD_REQUEST, "이 투표에 없는 선택지입니다."),
  POLL_SINGLE_CHOICE(HttpStatus.BAD_REQUEST, "이 투표는 하나만 고를 수 있습니다."),
  POLL_OPTION_DUPLICATE(HttpStatus.CONFLICT, "같은 선택지가 이미 있습니다."),
  POLL_ADD_NOT_ALLOWED(HttpStatus.FORBIDDEN, "이 투표는 선택지를 더할 수 없습니다."),
  POLL_OPTIONS_FULL(HttpStatus.CONFLICT, "선택지는 20개까지 둘 수 있습니다.");

  private final HttpStatus status;
  private final String message;

  PollErrorCode(HttpStatus status, String message) {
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
