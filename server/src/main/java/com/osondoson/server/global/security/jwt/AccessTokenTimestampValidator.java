package com.osondoson.server.global.security.jwt;

import java.time.Clock;
import java.time.Duration;
import java.util.ArrayList;
import java.util.List;
import org.springframework.security.oauth2.core.OAuth2Error;
import org.springframework.security.oauth2.core.OAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2TokenValidatorResult;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtTimestampValidator;

/**
 * JwtTimestampValidator의 실패에 전용 에러 코드를 붙인다.
 * 기본 에러 코드는 다른 실패와 같은 "invalid_token"이라, 메시지 문자열을 보지 않고는
 * 만료(TOKEN_EXPIRED)와 위조(TOKEN_INVALID)를 구분할 수 없기 때문이다.
 */
public class AccessTokenTimestampValidator implements OAuth2TokenValidator<Jwt> {

  public static final String TOKEN_EXPIRED_ERROR_CODE = "token_expired";

  private final JwtTimestampValidator delegate;

  public AccessTokenTimestampValidator(Duration clockSkew, Clock clock) {
    this.delegate = new JwtTimestampValidator(clockSkew);
    this.delegate.setClock(clock);
  }

  @Override
  public OAuth2TokenValidatorResult validate(Jwt token) {
    OAuth2TokenValidatorResult result = delegate.validate(token);
    if (!result.hasErrors()) {
      return result;
    }
    List<OAuth2Error> errors = new ArrayList<>();
    for (OAuth2Error error : result.getErrors()) {
      errors.add(new OAuth2Error(TOKEN_EXPIRED_ERROR_CODE, error.getDescription(), error.getUri()));
    }
    return OAuth2TokenValidatorResult.failure(errors);
  }
}
