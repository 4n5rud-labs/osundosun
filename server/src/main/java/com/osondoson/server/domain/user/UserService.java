package com.osondoson.server.domain.user;

import com.osondoson.server.domain.auth.AuthErrorCode;
import com.osondoson.server.domain.legal.ConsentService;
import com.osondoson.server.domain.user.dto.MeResponse;
import com.osondoson.server.domain.user.dto.UpdateMeRequest;
import com.osondoson.server.domain.user.entity.AppUser;
import com.osondoson.server.domain.user.repository.AppUserRepository;
import com.osondoson.server.global.error.CustomException;
import java.time.Clock;
import java.time.Instant;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 내 계정 조회와 수정. 탈퇴는 지울 것이 많아 WithdrawalService로 나눴다. */
@Service
@RequiredArgsConstructor
public class UserService {

  private final AppUserRepository appUserRepository;
  private final UserStatusCache userStatusCache;
  private final ConsentService consentService;
  private final Clock clock;

  /** UserController.getMe가 부른다. 내 정보와 약관 동의가 필요한지를 함께 돌려준다(앱이 요청을 한 번만 보내도록). */
  @Transactional(readOnly = true)
  public MeResponse getMe(UUID userId) {
    return MeResponse.of(findUser(userId), consentService.isConsentRequired(userId));
  }

  /** UserController.updateMe가 부른다. 이름이 바뀌면 상태(ONBOARDING에서 ACTIVE)도 바뀔 수 있어서 캐시를 비운다. */
  @Transactional
  public MeResponse updateMe(UUID userId, UpdateMeRequest request) {
    AppUser user = findUser(userId);
    Instant now = Instant.now(clock);
    if (request.name() != null) {
      user.updateName(request.name().strip(), now);
    }
    if (request.color() != null) {
      user.changeColor(request.color(), now);
    }
    userStatusCache.evict(userId);
    return MeResponse.of(user, consentService.isConsentRequired(userId));
  }

  /**
   * 서명이 유효한 토큰인데 사용자가 없다면(DB 초기화 등) 그 토큰은 더 이상 쓸 수 없는 토큰이다.
   */
  private AppUser findUser(UUID userId) {
    return appUserRepository.findById(userId)
        .orElseThrow(() -> new CustomException(AuthErrorCode.TOKEN_INVALID));
  }
}
