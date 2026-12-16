package com.osondoson.server.global.error;

import org.springframework.http.HttpStatus;

/**
 * 에러 코드 계약. enum이 구현하므로 name()은 enum 상수 이름이 되고, 그것이 응답의 code 값이다.
 * status()는 HTTP 상태, message()는 ProblemDetail.detail에 들어가는 사람용 문장이다.
 * 앱은 message가 아니라 code로 분기하고 화면 문구는 앱이 정한다(문구를 바꿔도 서버 배포가 필요 없게).
 */
public interface ErrorCode {
  String name();
  HttpStatus status();
  String message();
}
