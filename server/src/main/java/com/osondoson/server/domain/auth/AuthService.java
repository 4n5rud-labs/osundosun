package com.osondoson.server.domain.auth;

import com.osondoson.server.domain.auth.dto.LoginRequest;
import com.osondoson.server.domain.auth.dto.LoginResponse;
import com.osondoson.server.domain.auth.entity.AuthSession;
import com.osondoson.server.domain.auth.entity.SessionRevokeReason;
import com.osondoson.server.domain.auth.repository.AuthSessionRepository;
import com.osondoson.server.domain.auth.social.Provider;
import com.osondoson.server.domain.auth.social.SocialIdentity;
import com.osondoson.server.domain.auth.social.SocialTokenVerifierRegistry;
import com.osondoson.server.domain.user.entity.AppUser;
import com.osondoson.server.domain.user.entity.UserIdentity;
import com.osondoson.server.domain.user.repository.AppUserRepository;
import com.osondoson.server.domain.user.repository.UserIdentityRepository;
import com.osondoson.server.global.error.CustomException;
import java.time.Clock;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * 소셜 로그인으로 계정을 찾거나 만들고, 기기별 세션을 연다.
 * 토큰 발급과 교체 자체는 RefreshTokenService가 맡고, 여기서는 "누구인가"와 "어느 기기인가"만 정한다.
 * @Transactional 대신 TransactionTemplate을 쓰는 이유는 login 안의 주석에 있다.
 */
@Service
@RequiredArgsConstructor
public class AuthService {

  private final SocialTokenVerifierRegistry socialTokenVerifierRegistry;
  private final AppUserRepository appUserRepository;
  private final UserIdentityRepository userIdentityRepository;
  private final AuthSessionRepository authSessionRepository;
  private final RefreshTokenService refreshTokenService;
  private final TransactionTemplate transactionTemplate;
  private final Clock clock;

  /** AuthController.login이 부른다. 소셜 ID 토큰을 검증하고, 계정과 세션을 만든 뒤 토큰 쌍과 새 가입 여부를 돌려준다. */
  public LoginResponse login(Provider provider, LoginRequest request) {
    // 소셜 토큰 검증은 JWKS를 내려받을 수 있어서, DB 커넥션을 잡기 전(트랜잭션 밖)에 끝낸다.
    SocialIdentity socialIdentity =
        socialTokenVerifierRegistry.verify(provider, request.idToken(), request.nonce());
    return transactionTemplate.execute(status -> loginWithVerifiedIdentity(socialIdentity, request.deviceId()));
  }

  /** 검증이 끝난 소셜 신원으로 로그인한다. 정지 계정은 세션을 만들기 전에 막는다. */
  private LoginResponse loginWithVerifiedIdentity(SocialIdentity socialIdentity, String deviceId) {
    Instant now = Instant.now(clock);
    LoginUser loginUser = findOrRegisterUser(socialIdentity, now);
    if (loginUser.user().isDisabled()) {
      throw new CustomException(AuthErrorCode.ACCOUNT_DISABLED);
    }

    AuthSession session = startSession(loginUser.user().getId(), deviceId, now);
    TokenPair tokenPair = refreshTokenService.issueTokenPair(session);
    return LoginResponse.of(tokenPair, loginUser.isNewUser());
  }

  /** AuthController.refresh가 부른다. 규칙은 RefreshTokenService.refresh에 있다. */
  public TokenPair refresh(String refreshToken) {
    return refreshTokenService.refresh(refreshToken);
  }

  /** AuthController.logout이 부른다. 남의 리프레시 토큰으로는 로그아웃할 수 없다(RefreshTokenService.revokeSession). */
  public void logout(UUID userId, String refreshToken) {
    refreshTokenService.revokeSession(userId, refreshToken);
  }

  /**
   * provider + subject로만 계정을 찾는다. 이메일이 같다고 다른 소셜 계정과 합치지 않는다.
   */
  private LoginUser findOrRegisterUser(SocialIdentity socialIdentity, Instant now) {
    Optional<UserIdentity> existingIdentity = userIdentityRepository.findByProviderAndSubject(
        socialIdentity.provider(), socialIdentity.subject());
    if (existingIdentity.isPresent()) {
      UserIdentity identity = existingIdentity.get();
      identity.recordLogin(socialIdentity.email(), now);
      AppUser user = appUserRepository.findById(identity.getUserId())
          .orElseThrow(() -> new IllegalStateException("User not found for identity " + identity.getId()));
      return new LoginUser(user, false);
    }

    AppUser newUser = appUserRepository.save(AppUser.createForOnboarding(now));
    userIdentityRepository.save(UserIdentity.create(
        newUser.getId(), socialIdentity.provider(), socialIdentity.subject(), socialIdentity.email(), now));
    return new LoginUser(newUser, true);
  }

  /**
   * 같은 기기에서 다시 로그인하면 이전 세션(과 그 리프레시 토큰)은 더 이상 쓸 수 없다.
   */
  private AuthSession startSession(UUID userId, String deviceId, Instant now) {
    authSessionRepository.revokeActiveSession(userId, deviceId, SessionRevokeReason.NEW_LOGIN, now);
    return authSessionRepository.save(AuthSession.start(userId, deviceId, now));
  }

  /** 찾았거나 새로 만든 사용자와, 새로 만들었는지 여부. */
  private record LoginUser(AppUser user, boolean isNewUser) {
  }
}
