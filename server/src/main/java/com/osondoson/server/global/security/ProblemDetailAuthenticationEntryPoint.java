package com.osondoson.server.global.security;

import com.osondoson.server.domain.auth.AuthErrorCode;
import com.osondoson.server.global.error.CustomException;
import com.osondoson.server.global.security.jwt.AccessTokenTimestampValidator;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.http.HttpHeaders;
import org.springframework.security.core.AuthenticationException;
import org.springframework.security.oauth2.core.OAuth2AuthenticationException;
import org.springframework.security.oauth2.core.OAuth2Error;
import org.springframework.security.oauth2.jwt.JwtValidationException;
import org.springframework.security.web.AuthenticationEntryPoint;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerExceptionResolver;

/**
 * 401 응답을 GlobalExceptionHandler로 넘겨 다른 에러와 같은 ProblemDetail 형식으로 내려준다.
 * - 토큰 없음: AUTH_REQUIRED
 * - 토큰 만료: TOKEN_EXPIRED
 * - 그 외(위조, 형식 오류, 다른 발급자): TOKEN_INVALID
 */
@Component
public class ProblemDetailAuthenticationEntryPoint implements AuthenticationEntryPoint {

  private final HandlerExceptionResolver handlerExceptionResolver;

  public ProblemDetailAuthenticationEntryPoint(
      @Qualifier("handlerExceptionResolver") HandlerExceptionResolver handlerExceptionResolver) {
    this.handlerExceptionResolver = handlerExceptionResolver;
  }

  @Override
  public void commence(
      HttpServletRequest request,
      HttpServletResponse response,
      AuthenticationException exception) {
    AuthErrorCode errorCode = resolveErrorCode(exception);
    response.setHeader(HttpHeaders.WWW_AUTHENTICATE, wwwAuthenticateValue(errorCode));
    handlerExceptionResolver.resolveException(request, response, null, new CustomException(errorCode));
  }

  /** 인증 실패 원인을 앱이 분기할 에러 코드로 바꾼다. 앱은 TOKEN_EXPIRED일 때만 리프레시를 시도하고, TOKEN_INVALID면 로그인 화면으로 보낸다. */
  private AuthErrorCode resolveErrorCode(AuthenticationException exception) {
    // 토큰이 아예 없으면 OAuth2AuthenticationException이 아닌 InsufficientAuthenticationException이 온다.
    if (!(exception instanceof OAuth2AuthenticationException)) {
      return AuthErrorCode.AUTH_REQUIRED;
    }
    if (isExpired(exception)) {
      return AuthErrorCode.TOKEN_EXPIRED;
    }
    return AuthErrorCode.TOKEN_INVALID;
  }

  /** JwtValidationException은 OAuth2AuthenticationException 안쪽 cause로 감싸져 오므로 cause 사슬을 끝까지 따라가며 찾는다. */
  private boolean isExpired(Throwable exception) {
    Throwable cause = exception;
    while (cause != null) {
      if (cause instanceof JwtValidationException validationException) {
        return hasExpiredError(validationException);
      }
      cause = cause.getCause();
    }
    return false;
  }

  private boolean hasExpiredError(JwtValidationException exception) {
    for (OAuth2Error error : exception.getErrors()) {
      if (AccessTokenTimestampValidator.TOKEN_EXPIRED_ERROR_CODE.equals(error.getErrorCode())) {
        return true;
      }
    }
    return false;
  }

  /** RFC 6750 형식의 WWW-Authenticate 값. 토큰이 없으면 error를 붙이지 않고, 토큰이 잘못됐으면 invalid_token을 붙인다. */
  private String wwwAuthenticateValue(AuthErrorCode errorCode) {
    if (errorCode == AuthErrorCode.AUTH_REQUIRED) {
      return "Bearer";
    }
    return "Bearer error=\"invalid_token\"";
  }
}
