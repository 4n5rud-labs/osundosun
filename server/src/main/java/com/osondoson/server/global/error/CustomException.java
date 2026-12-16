package com.osondoson.server.global.error;

/**
 * 서비스 계층이 업무 규칙 위반을 알릴 때 던지는 유일한 예외.
 * 도메인마다 예외 클래스를 만들지 않고 ErrorCode만 바꿔 끼운다. HTTP 상태와 메시지가 ErrorCode에 같이 있어서
 * GlobalExceptionHandler 한 곳에서 응답을 만들 수 있기 때문이다.
 * RuntimeException이라 @Transactional 메서드 안에서 던지면 그 트랜잭션은 롤백된다.
 */
public class CustomException extends RuntimeException {
  private final ErrorCode errorCode;

  public CustomException(ErrorCode errorCode) {
    super(errorCode.message());
    this.errorCode = errorCode;
  }

  public ErrorCode getErrorCode() {
    return errorCode;
  }
}
