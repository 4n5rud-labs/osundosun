package com.osondoson.server.global.security;

import com.osondoson.server.global.error.CommonErrorCode;
import com.osondoson.server.global.error.CustomException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.web.access.AccessDeniedHandler;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerExceptionResolver;

/**
 * Spring Security의 403을 GlobalExceptionHandler로 넘겨 ACCESS_DENIED ProblemDetail로 내려 준다.
 * 보안 필터는 DispatcherServlet 바깥이라 @RestControllerAdvice가 닿지 않는다. 그래서 HandlerExceptionResolver를 직접 불러
 * 컨트롤러 예외와 같은 경로로 응답을 만든다.
 */
@Component
public class ProblemDetailAccessDeniedHandler implements AccessDeniedHandler {

  private final HandlerExceptionResolver handlerExceptionResolver;

  public ProblemDetailAccessDeniedHandler(
      @Qualifier("handlerExceptionResolver") HandlerExceptionResolver handlerExceptionResolver) {
    this.handlerExceptionResolver = handlerExceptionResolver;
  }

  @Override
  public void handle(
      HttpServletRequest request,
      HttpServletResponse response,
      AccessDeniedException exception) {
    handlerExceptionResolver.resolveException(
        request, response, null, new CustomException(CommonErrorCode.ACCESS_DENIED));
  }
}
