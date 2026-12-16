package com.osondoson.server.domain.media;

import com.osondoson.server.global.error.ErrorCode;
import org.springframework.http.HttpStatus;

public enum MediaErrorCode implements ErrorCode {
  MEDIA_TYPE_UNSUPPORTED(HttpStatus.BAD_REQUEST, "JPEG, PNG, HEIC, WebP 사진만 올릴 수 있습니다."),
  MEDIA_TOO_LARGE(HttpStatus.BAD_REQUEST, "사진 한 장은 20MB까지 올릴 수 있습니다."),
  MEDIA_THUMB_TOO_LARGE(HttpStatus.BAD_REQUEST, "작은 사진은 1MB까지 올릴 수 있습니다."),
  MEDIA_NOT_FOUND(HttpStatus.NOT_FOUND, "올린 사진을 찾을 수 없습니다. 다시 올려 주세요."),
  MEDIA_NOT_UPLOADED(HttpStatus.CONFLICT, "사진이 아직 다 올라가지 않았습니다. 잠시 뒤에 다시 시도해 주세요."),
  MEDIA_ALREADY_USED(HttpStatus.CONFLICT, "이미 쓰인 사진입니다.");

  private final HttpStatus status;
  private final String message;

  MediaErrorCode(HttpStatus status, String message) {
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
