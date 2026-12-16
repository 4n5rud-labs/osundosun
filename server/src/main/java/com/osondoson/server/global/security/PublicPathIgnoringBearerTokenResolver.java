package com.osondoson.server.global.security;

import jakarta.servlet.http.HttpServletRequest;
import org.springframework.security.oauth2.server.resource.web.BearerTokenResolver;
import org.springframework.security.oauth2.server.resource.web.DefaultBearerTokenResolver;
import org.springframework.security.web.util.matcher.RequestMatcher;

/**
 * 로그인/토큰 갱신 같은 공개 경로에서는 Authorization 헤더를 무시한다.
 * 앱이 만료된 액세스 토큰을 습관적으로 붙여 보내도 refresh가 TOKEN_EXPIRED로 막히지 않게 하기 위해서다.
 */
public class PublicPathIgnoringBearerTokenResolver implements BearerTokenResolver {

  private final DefaultBearerTokenResolver delegate = new DefaultBearerTokenResolver();
  private final RequestMatcher publicPaths;

  public PublicPathIgnoringBearerTokenResolver(RequestMatcher publicPaths) {
    this.publicPaths = publicPaths;
  }

  @Override
  public String resolve(HttpServletRequest request) {
    if (publicPaths.matches(request)) {
      return null;
    }
    return delegate.resolve(request);
  }
}
