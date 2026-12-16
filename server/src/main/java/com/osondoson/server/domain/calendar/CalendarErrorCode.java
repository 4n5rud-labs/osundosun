package com.osondoson.server.domain.calendar;

import com.osondoson.server.global.error.ErrorCode;
import org.springframework.http.HttpStatus;

public enum CalendarErrorCode implements ErrorCode {
  EVENT_NOT_FOUND(HttpStatus.NOT_FOUND, "일정을 찾을 수 없습니다."),
  EVENT_RANGE_INVALID(HttpStatus.BAD_REQUEST, "끝나는 때는 시작보다 뒤로 골라 주세요."),
  EVENT_QUERY_RANGE_INVALID(HttpStatus.BAD_REQUEST, "일정은 한 번에 62일까지 볼 수 있습니다."),
  EVENT_ATTENDEE_INVALID(HttpStatus.BAD_REQUEST, "함께할 사람은 지금 가족 구성원 중에서 골라 주세요."),
  LINKED_CALENDAR_NOT_SHARED(HttpStatus.CONFLICT, "나누기로 한 캘린더의 일정만 올릴 수 있습니다.");

  private final HttpStatus status;
  private final String message;

  CalendarErrorCode(HttpStatus status, String message) {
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
