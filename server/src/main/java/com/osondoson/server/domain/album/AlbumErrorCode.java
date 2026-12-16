package com.osondoson.server.domain.album;

import com.osondoson.server.global.error.ErrorCode;
import org.springframework.http.HttpStatus;

public enum AlbumErrorCode implements ErrorCode {
  PHOTO_NOT_FOUND(HttpStatus.NOT_FOUND, "사진을 찾을 수 없습니다."),
  NOT_PHOTO_UPLOADER(HttpStatus.FORBIDDEN, "올린 사람만 고치거나 지울 수 있습니다."),
  FOLDER_NOT_FOUND(HttpStatus.NOT_FOUND, "폴더를 찾을 수 없습니다."),
  BUCKET_FOLDER_LOCKED(HttpStatus.CONFLICT, "버킷리스트 폴더는 이름을 바꾸거나 지울 수 없습니다."),
  COMMENT_NOT_FOUND(HttpStatus.NOT_FOUND, "댓글을 찾을 수 없습니다."),
  NOT_COMMENT_AUTHOR(HttpStatus.FORBIDDEN, "쓴 사람만 지울 수 있습니다."),
  ALBUM_CURSOR_INVALID(HttpStatus.BAD_REQUEST, "목록을 이어서 불러오지 못했습니다. 처음부터 다시 불러와 주세요.");

  private final HttpStatus status;
  private final String message;

  AlbumErrorCode(HttpStatus status, String message) {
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
