package com.osondoson.server.global.error;

import java.util.ArrayList;
import java.util.List;
import lombok.extern.slf4j.Slf4j;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.validation.FieldError;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.context.request.WebRequest;
import org.springframework.web.servlet.mvc.method.annotation.ResponseEntityExceptionHandler;

/**
 * 모든 에러 응답을 RFC 9457 ProblemDetail(application/problem+json)에 code 속성을 붙여 내려준다.
 */
@Slf4j
@RestControllerAdvice
public class GlobalExceptionHandler extends ResponseEntityExceptionHandler {

  private static final String CODE_PROPERTY = "code";
  private static final String ERRORS_PROPERTY = "errors";

  /** 서비스가 던진 CustomException을 ErrorCode의 상태 코드와 code가 붙은 ProblemDetail로 바꾼다. */
  @ExceptionHandler(CustomException.class)
  public ResponseEntity<ProblemDetail> handleCustomException(CustomException exception) {
    ErrorCode errorCode = exception.getErrorCode();
    return ResponseEntity.status(errorCode.status()).body(createProblemDetail(errorCode));
  }

  /**
   * 유니크 제약 위반. 대부분 같은 요청이 거의 동시에 두 번 온 경우다(버튼 두 번 누르기, 첫 소셜 로그인이 겹침 등).
   * 서비스마다 미리 확인하고 ON CONFLICT도 쓰지만, 확인과 INSERT 사이의 틈은 DB 제약만 확실히 막는다.
   * 그래서 마지막 그물로 500 대신 409 CONFLICT를 돌려준다. 사용자 입장에서는 이미 처리된 요청이라 서버 오류 화면을 띄우면 안 된다.
   * 원인 확인을 위해 제약 이름이 담긴 메시지는 로그에만 남긴다.
   */
  @ExceptionHandler(DataIntegrityViolationException.class)
  public ResponseEntity<ProblemDetail> handleDataIntegrityViolation(DataIntegrityViolationException exception) {
    log.warn("Data integrity violation: {}", exception.getMostSpecificCause().getMessage());
    ErrorCode errorCode = CommonErrorCode.CONFLICT;
    return ResponseEntity.status(errorCode.status()).body(createProblemDetail(errorCode));
  }

  /** 예상하지 못한 예외는 스택 트레이스를 로그로만 남기고, 응답에는 INTERNAL_ERROR만 내려 내부 정보가 새지 않게 한다. */
  @ExceptionHandler(Exception.class)
  public ResponseEntity<ProblemDetail> handleUnknownException(Exception exception) {
    log.error("Unhandled exception", exception);
    ErrorCode errorCode = CommonErrorCode.INTERNAL_ERROR;
    return ResponseEntity.status(errorCode.status()).body(createProblemDetail(errorCode));
  }

  /**
   * @Valid 검증 실패. INVALID_INPUT에 errors(필드 이름과 메시지 목록)를 붙여 돌려준다.
   * 앱은 errors[].field로 어느 입력 칸에 빨간 안내를 띄울지 고른다.
   */
  @Override
  protected ResponseEntity<Object> handleMethodArgumentNotValid(
      MethodArgumentNotValidException exception,
      HttpHeaders headers,
      HttpStatusCode status,
      WebRequest request) {
    ErrorCode errorCode = CommonErrorCode.INVALID_INPUT;
    ProblemDetail problemDetail = createProblemDetail(errorCode);
    problemDetail.setProperty(ERRORS_PROPERTY, toFieldErrorResponses(exception.getFieldErrors()));
    return ResponseEntity.status(errorCode.status()).headers(headers).body(problemDetail);
  }

  /**
   * 깨진 JSON, 없는 경로처럼 Spring MVC가 직접 만드는 ProblemDetail에도 code를 붙인다.
   */
  @Override
  protected ResponseEntity<Object> handleExceptionInternal(
      Exception exception,
      Object body,
      HttpHeaders headers,
      HttpStatusCode statusCode,
      WebRequest request) {
    ResponseEntity<Object> response =
        super.handleExceptionInternal(exception, body, headers, statusCode, request);
    if (response != null && response.getBody() instanceof ProblemDetail problemDetail) {
      CommonErrorCode errorCode = CommonErrorCode.fromStatus(statusCode);
      problemDetail.setProperty(CODE_PROPERTY, errorCode.name());
    }
    return response;
  }

  /** ErrorCode 하나로 ProblemDetail을 만든다. 모든 응답이 같은 모양(code 속성 포함)이 되도록 이 메서드만 거친다. */
  private ProblemDetail createProblemDetail(ErrorCode errorCode) {
    ProblemDetail problemDetail =
        ProblemDetail.forStatusAndDetail(errorCode.status(), errorCode.message());
    problemDetail.setProperty(CODE_PROPERTY, errorCode.name());
    return problemDetail;
  }

  private List<FieldErrorResponse> toFieldErrorResponses(List<FieldError> fieldErrors) {
    List<FieldErrorResponse> responses = new ArrayList<>();
    for (FieldError fieldError : fieldErrors) {
      responses.add(new FieldErrorResponse(fieldError.getField(), fieldError.getDefaultMessage()));
    }
    return responses;
  }

  /** 입력 검증 실패 한 건. field는 요청 JSON의 필드 경로(예: options[0]), message는 검증 애너테이션의 메시지다. */
  public record FieldErrorResponse(String field, String message) {
  }
}
