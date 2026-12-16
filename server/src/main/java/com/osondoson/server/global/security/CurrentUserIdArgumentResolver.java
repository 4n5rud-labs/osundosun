package com.osondoson.server.global.security;

import com.osondoson.server.domain.auth.AuthErrorCode;
import com.osondoson.server.global.error.CustomException;
import java.util.UUID;
import org.springframework.core.MethodParameter;
import org.springframework.web.bind.support.WebDataBinderFactory;
import org.springframework.web.context.request.NativeWebRequest;
import org.springframework.web.method.support.HandlerMethodArgumentResolver;
import org.springframework.web.method.support.ModelAndViewContainer;

/**
 * @CurrentUserId UUID 파라미터에 로그인 사용자 ID를 넣어 준다. Spring MVC의 @AuthenticationPrincipal과 같은 역할이다.
 * 컨트롤러마다 SecurityContextHolder를 직접 꺼내지 않게 하고, 서비스에는 UUID만 넘겨 서비스가 Spring Security를 모르게 하려고 만들었다.
 * WebMvcConfig.addArgumentResolvers에서 등록한다.
 */
public class CurrentUserIdArgumentResolver implements HandlerMethodArgumentResolver {

  /** @CurrentUserId가 붙은 UUID 파라미터만 맡는다. 타입이 다르면 다른 리졸버에 넘긴다. */
  @Override
  public boolean supportsParameter(MethodParameter parameter) {
    return parameter.hasParameterAnnotation(CurrentUserId.class)
        && parameter.getParameterType().equals(UUID.class);
  }

  /** 로그인 사용자 ID를 돌려준다. 공개 경로에 실수로 @CurrentUserId를 붙인 경우를 대비해 없으면 AUTH_REQUIRED(401)로 막는다. */
  @Override
  public Object resolveArgument(
      MethodParameter parameter,
      ModelAndViewContainer mavContainer,
      NativeWebRequest webRequest,
      WebDataBinderFactory binderFactory) {
    UUID userId = AuthenticatedUser.findUserId();
    if (userId == null) {
      throw new CustomException(AuthErrorCode.AUTH_REQUIRED);
    }
    return userId;
  }
}
