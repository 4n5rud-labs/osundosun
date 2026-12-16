package com.osondoson.server.global.security;

import java.util.UUID;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;

/**
 * SecurityContext에서 액세스 토큰의 사용자 ID를 꺼낸다.
 */
public final class AuthenticatedUser {

  private AuthenticatedUser() {
  }

  /**
   * 액세스 토큰의 sub(사용자 ID)를 돌려준다. 인증되지 않은 요청이면 null을 돌려준다.
   * CurrentUserIdArgumentResolver(컨트롤러 파라미터 주입)와 UserStatusInterceptor(탈퇴, 정지 계정 차단)가 부른다.
   * 예외 대신 null을 돌려주는 이유: 공개 경로(로그인, 약관)에서는 토큰이 없는 것이 정상이라, 막을지는 부르는 쪽이 정한다.
   */
  public static UUID findUserId() {
    Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
    if (!(authentication instanceof JwtAuthenticationToken jwtAuthentication)) {
      return null;
    }
    return UUID.fromString(jwtAuthentication.getToken().getSubject());
  }
}
