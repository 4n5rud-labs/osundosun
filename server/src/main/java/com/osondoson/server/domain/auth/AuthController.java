package com.osondoson.server.domain.auth;

import com.osondoson.server.domain.auth.dto.LoginRequest;
import com.osondoson.server.domain.auth.dto.LoginResponse;
import com.osondoson.server.domain.auth.dto.RefreshTokenRequest;
import com.osondoson.server.domain.auth.dto.TokenPairResponse;
import com.osondoson.server.domain.auth.social.Provider;
import com.osondoson.server.global.security.CurrentUserId;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * 로그인, 토큰 갱신, 로그아웃 API. 비즈니스 규칙은 AuthService와 RefreshTokenService에 있고 여기서는 HTTP만 다룬다.
 * login과 refresh는 SecurityConfig의 공개 경로라 액세스 토큰 없이 부른다.
 */
@RestController
@RequestMapping("/api/v1/auth")
@RequiredArgsConstructor
public class AuthController {

  private final AuthService authService;

  /**
   * POST /api/v1/auth/login/{google|kakao}. 앱이 소셜 SDK로 받은 ID 토큰을 보내면 우리 토큰 쌍을 돌려준다.
   * 응답의 isNewUser가 true면 앱은 이름 입력과 약관 동의(온보딩) 화면으로 간다.
   */
  @PostMapping("/login/{provider}")
  public LoginResponse login(
      @PathVariable("provider") String provider,
      @Valid @RequestBody LoginRequest request) {
    return authService.login(Provider.fromPathValue(provider), request);
  }

  /** POST /api/v1/auth/refresh. 리프레시 토큰을 새 토큰 쌍으로 바꾼다. 리프레시 토큰도 매번 새것으로 바뀌므로 앱은 둘 다 저장해야 한다. */
  @PostMapping("/refresh")
  public TokenPairResponse refresh(@Valid @RequestBody RefreshTokenRequest request) {
    return TokenPairResponse.from(authService.refresh(request.refreshToken()));
  }

  /**
   * POST /api/v1/auth/logout. 이 기기의 세션을 끊는다. 돌려줄 내용이 없어 204를 쓴다.
   * 리프레시 토큰을 받는 이유: 한 사람이 폰과 태블릿에 동시에 로그인할 수 있어서, 어느 기기의 세션인지 토큰으로 가린다.
   */
  @PostMapping("/logout")
  public ResponseEntity<Void> logout(
      @CurrentUserId UUID userId,
      @Valid @RequestBody RefreshTokenRequest request) {
    authService.logout(userId, request.refreshToken());
    return ResponseEntity.noContent().build();
  }
}
