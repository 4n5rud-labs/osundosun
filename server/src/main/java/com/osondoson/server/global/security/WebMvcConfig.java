package com.osondoson.server.global.security;

import com.osondoson.server.domain.user.UserStatusCache;
import java.util.List;
import lombok.RequiredArgsConstructor;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.method.support.HandlerMethodArgumentResolver;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

/**
 * @CurrentUserId 리졸버와 계정 상태 인터셉터를 등록한다.
 * 인터셉터는 보안 필터 뒤(컨트롤러 직전)에 돌아서, 토큰 검증이 끝난 요청만 계정 상태를 본다.
 */
@Configuration
@RequiredArgsConstructor
public class WebMvcConfig implements WebMvcConfigurer {

  private final UserStatusCache userStatusCache;

  @Override
  public void addArgumentResolvers(List<HandlerMethodArgumentResolver> resolvers) {
    resolvers.add(new CurrentUserIdArgumentResolver());
  }

  @Override
  public void addInterceptors(InterceptorRegistry registry) {
    registry.addInterceptor(new UserStatusInterceptor(userStatusCache));
  }
}
