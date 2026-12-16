package com.osondoson.server.domain.family;

import com.osondoson.server.global.error.ErrorCode;
import org.springframework.http.HttpStatus;

/** 가족 도메인 에러 코드. INVITE_EXPIRED는 410(GONE)으로 구분해 앱이 "만료된 초대" 실패 화면을 띄운다. */
public enum FamilyErrorCode implements ErrorCode {
  /** 없는 가족과 내가 속하지 않은 가족을 구분하지 않는다. 남의 가족이 있는지 알려 주지 않기 위해서다. */
  FAMILY_NOT_FOUND(HttpStatus.NOT_FOUND, "가족을 찾을 수 없습니다."),
  NOT_FAMILY_OWNER(HttpStatus.FORBIDDEN, "가족을 만든 사람만 할 수 있습니다."),
  MEMBER_NOT_FOUND(HttpStatus.NOT_FOUND, "이 가족의 구성원이 아닙니다."),
  CANNOT_REMOVE_SELF(HttpStatus.BAD_REQUEST, "나는 내보낼 수 없습니다. 가족 나가기를 써 주세요."),
  PROFILE_REQUIRED(HttpStatus.CONFLICT, "내 이름을 먼저 정해 주세요."),
  ALREADY_FAMILY_MEMBER(HttpStatus.CONFLICT, "이미 이 가족의 구성원입니다."),
  FAMILY_FULL(HttpStatus.CONFLICT, "가족 인원이 가득 찼습니다. 50명까지 함께할 수 있습니다."),
  /** 없는 링크와 새 링크를 받아 무효가 된 링크를 구분하지 않는다. 둘 다 "가족에게 새 링크를 받아 달라"가 할 일이다. */
  INVITE_LINK_INVALID(HttpStatus.NOT_FOUND, "쓸 수 없는 초대 링크입니다. 가족에게 새 링크를 받아 주세요."),
  INVITE_EXPIRED(HttpStatus.GONE, "초대 링크의 유효시간이 지났습니다. 가족에게 새 링크를 받아 주세요."),
  NICKNAME_TARGET_INVALID(HttpStatus.BAD_REQUEST, "호칭을 붙일 수 없는 사람입니다.");

  private final HttpStatus status;
  private final String message;

  FamilyErrorCode(HttpStatus status, String message) {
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
