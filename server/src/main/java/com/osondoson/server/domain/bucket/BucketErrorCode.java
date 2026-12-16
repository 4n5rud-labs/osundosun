package com.osondoson.server.domain.bucket;

import com.osondoson.server.global.error.ErrorCode;
import org.springframework.http.HttpStatus;

public enum BucketErrorCode implements ErrorCode {
  BUCKET_NOT_FOUND(HttpStatus.NOT_FOUND, "버킷리스트에서 찾을 수 없습니다."),
  NOT_BUCKET_PROPOSER(HttpStatus.FORBIDDEN, "올린 사람만 고치거나 지울 수 있습니다."),
  BUCKET_ALREADY_DONE(HttpStatus.CONFLICT, "이미 해낸 버킷입니다."),
  BUCKET_MEMBER_INVALID(HttpStatus.BAD_REQUEST, "함께할 사람은 지금 가족 구성원 중에서 골라 주세요."),
  BUCKET_DONE_DATE_INVALID(HttpStatus.BAD_REQUEST, "해낸 날은 오늘이나 그 전으로 골라 주세요."),
  COMMENT_NOT_FOUND(HttpStatus.NOT_FOUND, "한마디를 찾을 수 없습니다."),
  NOT_COMMENT_AUTHOR(HttpStatus.FORBIDDEN, "내가 쓴 한마디만 지울 수 있습니다.");

  private final HttpStatus status;
  private final String message;

  BucketErrorCode(HttpStatus status, String message) {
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
