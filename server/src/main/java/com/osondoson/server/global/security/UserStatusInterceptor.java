package com.osondoson.server.global.security;

import com.osondoson.server.domain.auth.AuthErrorCode;
import com.osondoson.server.domain.user.UserStatusCache;
import com.osondoson.server.domain.user.entity.UserStatus;
import com.osondoson.server.global.error.CustomException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.web.servlet.HandlerInterceptor;

/**
 * 액세스 토큰은 서명만 보고 통과하므로, 비활성화된 계정은 여기서 막는다.
 * 인터셉터에서 던진 예외도 GlobalExceptionHandler가 처리한다.
 */
@RequiredArgsConstructor
public class UserStatusInterceptor implements HandlerInterceptor {

  private final UserStatusCache userStatusCache;

  /**
   * 요청마다 계정 상태를 확인한다. 상태는 UserStatusCache에서 읽어 매 요청 DB 조회를 피한다.
   * 없는 계정이나 탈퇴 계정은 TOKEN_INVALID(앱이 로그인 화면으로), 정지 계정은 ACCOUNT_DISABLED를 돌려준다.
   * 탈퇴를 TOKEN_INVALID로 보내는 이유: 탈퇴 직후 다른 폰에 남은 액세스 토큰(최대 15분)도 바로 쓸 수 없게 하고,
   * 앱은 별도 분기 없이 로그아웃 흐름을 탄다.
   */
  @Override
  public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) {
    UUID userId = AuthenticatedUser.findUserId();
    if (userId == null) {
      return true;
    }
    UserStatus status = userStatusCache.findStatus(userId);
    if (status == null || status == UserStatus.WITHDRAWN) {
      throw new CustomException(AuthErrorCode.TOKEN_INVALID);
    }
    if (status == UserStatus.DISABLED) {
      throw new CustomException(AuthErrorCode.ACCOUNT_DISABLED);
    }
    return true;
  }
}
