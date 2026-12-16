package com.osondoson.server.domain.user;

import com.osondoson.server.domain.user.dto.MeResponse;
import com.osondoson.server.domain.user.dto.UpdateMeRequest;
import com.osondoson.server.global.security.CurrentUserId;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 내 계정 API(/api/v1/me). 조회, 이름과 색 바꾸기, 탈퇴. */
@RestController
@RequestMapping("/api/v1/me")
@RequiredArgsConstructor
public class UserController {

  private final UserService userService;
  private final WithdrawalService withdrawalService;

  /** GET /api/v1/me. 앱이 켜질 때마다 불러 status(ONBOARDING이면 이름 입력 화면)와 consentRequired(약관 동의 화면)를 본다. */
  @GetMapping
  public MeResponse getMe(@CurrentUserId UUID userId) {
    return userService.getMe(userId);
  }

  /** PATCH /api/v1/me. 보낸 필드만 바꾸고 바뀐 내 정보를 돌려준다. 온보딩 중이면 이름을 정하는 순간 ACTIVE가 된다. */
  @PatchMapping
  public MeResponse updateMe(
      @CurrentUserId UUID userId,
      @Valid @RequestBody UpdateMeRequest request) {
    return userService.updateMe(userId, request);
  }

  /** 탈퇴. 앱은 저장한 토큰을 지우고 첫 화면으로 간다. */
  @DeleteMapping
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void withdraw(@CurrentUserId UUID userId) {
    withdrawalService.withdraw(userId);
  }
}
