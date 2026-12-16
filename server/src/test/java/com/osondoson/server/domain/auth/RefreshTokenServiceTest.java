package com.osondoson.server.domain.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import com.osondoson.server.domain.auth.entity.AuthSession;
import com.osondoson.server.domain.auth.entity.RefreshToken;
import com.osondoson.server.domain.auth.entity.SessionRevokeReason;
import com.osondoson.server.domain.auth.repository.AuthSessionRepository;
import com.osondoson.server.domain.auth.repository.RefreshTokenRepository;
import com.osondoson.server.global.error.CustomException;
import com.osondoson.server.global.security.jwt.AccessTokenConfig;
import com.osondoson.server.global.security.jwt.AccessTokenIssuer;
import com.osondoson.server.global.security.jwt.JwtProperties;
import com.osondoson.server.support.MutableClock;
import java.time.Duration;
import java.time.Instant;
import java.util.Base64;
import java.util.HashMap;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

/**
 * 리프레시 토큰 교체 규칙을 DB 없이 확인한다. 저장소는 메모리 Map으로 흉내 낸다.
 */
class RefreshTokenServiceTest {

  private static final Instant START = Instant.parse("2026-11-03T00:00:00Z");

  private final Map<String, RefreshToken> tokensByHash = new HashMap<>();
  private final Map<UUID, RefreshToken> tokensById = new HashMap<>();
  private final Map<UUID, AuthSession> sessionsById = new HashMap<>();

  private MutableClock clock;
  private RefreshTokenService refreshTokenService;
  private AuthSession session;
  private UUID userId;

  @BeforeEach
  void setUp() {
    clock = new MutableClock(START);
    refreshTokenService = new RefreshTokenService(
        fakeRefreshTokenRepository(), fakeAuthSessionRepository(), accessTokenIssuer(), clock);

    userId = UUID.randomUUID();
    session = AuthSession.start(userId, "device-1", START);
    sessionsById.put(session.getId(), session);
  }

  @Test
  void refreshRotatesTokenAndExtendsExpiryFromLastUse() {
    TokenPair firstPair = refreshTokenService.issueTokenPair(session);
    clock.advance(Duration.ofDays(10));

    TokenPair secondPair = refreshTokenService.refresh(firstPair.refreshToken());

    assertThat(secondPair.refreshToken()).isNotEqualTo(firstPair.refreshToken());
    assertThat(secondPair.refreshTokenExpiresAt()).isEqualTo(clock.instant().plus(Duration.ofDays(90)));
    assertThat(secondPair.accessTokenExpiresAt()).isEqualTo(clock.instant().plus(Duration.ofMinutes(15)));
    assertThat(findToken(firstPair.refreshToken()).isRotated()).isTrue();
    assertThat(session.getLastUsedAt()).isEqualTo(clock.instant());
  }

  @Test
  void newTokenCanBeUsedForNextRefresh() {
    TokenPair firstPair = refreshTokenService.issueTokenPair(session);
    TokenPair secondPair = refreshTokenService.refresh(firstPair.refreshToken());
    clock.advance(Duration.ofMinutes(1));

    TokenPair thirdPair = refreshTokenService.refresh(secondPair.refreshToken());

    assertThat(thirdPair.refreshToken()).isNotEqualTo(secondPair.refreshToken());
    assertThat(session.isRevoked()).isFalse();
  }

  @Test
  void previousTokenWithinGracePeriodGetsFreshPair() {
    TokenPair firstPair = refreshTokenService.issueTokenPair(session);
    TokenPair lostPair = refreshTokenService.refresh(firstPair.refreshToken());
    clock.advance(Duration.ofSeconds(10));

    // 응답을 못 받은 앱이 같은 토큰으로 다시 요청한 경우
    TokenPair retryPair = refreshTokenService.refresh(firstPair.refreshToken());

    assertThat(retryPair.refreshToken()).isNotEqualTo(lostPair.refreshToken());
    assertThat(session.isRevoked()).isFalse();
    assertThat(findToken(lostPair.refreshToken()).isRotated()).isTrue();
    // 재시도로 받은 토큰은 정상적으로 계속 쓸 수 있다
    clock.advance(Duration.ofMinutes(5));
    assertThat(refreshTokenService.refresh(retryPair.refreshToken())).isNotNull();
  }

  @Test
  void previousTokenAfterGracePeriodRevokesWholeSession() {
    TokenPair firstPair = refreshTokenService.issueTokenPair(session);
    TokenPair secondPair = refreshTokenService.refresh(firstPair.refreshToken());
    clock.advance(Duration.ofSeconds(31));

    assertRefreshTokenInvalid(firstPair.refreshToken());

    assertThat(session.isRevoked()).isTrue();
    assertThat(session.getRevokeReason()).isEqualTo(SessionRevokeReason.REFRESH_TOKEN_REUSE);
    // 세션이 끊겼으니 정상 사용자 쪽 최신 토큰도 더 이상 못 쓴다
    assertRefreshTokenInvalid(secondPair.refreshToken());
  }

  @Test
  void olderThanPreviousTokenRevokesSessionEvenWithinGracePeriod() {
    TokenPair firstPair = refreshTokenService.issueTokenPair(session);
    TokenPair secondPair = refreshTokenService.refresh(firstPair.refreshToken());
    refreshTokenService.refresh(secondPair.refreshToken());
    clock.advance(Duration.ofSeconds(5));

    assertRefreshTokenInvalid(firstPair.refreshToken());

    assertThat(session.getRevokeReason()).isEqualTo(SessionRevokeReason.REFRESH_TOKEN_REUSE);
  }

  @Test
  void expiredTokenIsRejected() {
    TokenPair pair = refreshTokenService.issueTokenPair(session);
    clock.advance(Duration.ofDays(90));

    assertRefreshTokenInvalid(pair.refreshToken());
    assertThat(session.isRevoked()).isFalse();
  }

  @Test
  void unknownTokenIsRejected() {
    assertRefreshTokenInvalid("unknown-token");
  }

  @Test
  void logoutRevokesSessionAndBlocksRefresh() {
    TokenPair pair = refreshTokenService.issueTokenPair(session);

    refreshTokenService.revokeSession(userId, pair.refreshToken());

    assertThat(session.getRevokeReason()).isEqualTo(SessionRevokeReason.LOGOUT);
    assertRefreshTokenInvalid(pair.refreshToken());
  }

  @Test
  void logoutWithAnotherUsersTokenIsRejected() {
    TokenPair pair = refreshTokenService.issueTokenPair(session);

    assertThatThrownBy(() -> refreshTokenService.revokeSession(UUID.randomUUID(), pair.refreshToken()))
        .isInstanceOf(CustomException.class)
        .extracting(exception -> ((CustomException) exception).getErrorCode())
        .isEqualTo(AuthErrorCode.REFRESH_TOKEN_INVALID);
    assertThat(session.isRevoked()).isFalse();
  }

  @Test
  void logoutWithUnknownTokenDoesNothing() {
    refreshTokenService.revokeSession(userId, "unknown-token");

    assertThat(session.isRevoked()).isFalse();
  }

  private void assertRefreshTokenInvalid(String rawRefreshToken) {
    assertThatThrownBy(() -> refreshTokenService.refresh(rawRefreshToken))
        .isInstanceOf(CustomException.class)
        .extracting(exception -> ((CustomException) exception).getErrorCode())
        .isEqualTo(AuthErrorCode.REFRESH_TOKEN_INVALID);
  }

  private RefreshToken findToken(String rawRefreshToken) {
    return tokensByHash.get(hashKey(RefreshTokenService.hash(rawRefreshToken)));
  }

  private RefreshTokenRepository fakeRefreshTokenRepository() {
    RefreshTokenRepository repository = mock(RefreshTokenRepository.class);
    when(repository.save(any(RefreshToken.class))).thenAnswer(invocation -> {
      RefreshToken refreshToken = invocation.getArgument(0);
      tokensByHash.put(hashKey(refreshToken.getTokenHash()), refreshToken);
      tokensById.put(refreshToken.getId(), refreshToken);
      return refreshToken;
    });
    when(repository.findByTokenHashForUpdate(any())).thenAnswer(invocation -> {
      byte[] tokenHash = invocation.getArgument(0);
      return Optional.ofNullable(tokensByHash.get(hashKey(tokenHash)));
    });
    when(repository.findByIdForUpdate(any())).thenAnswer(invocation -> {
      UUID id = invocation.getArgument(0);
      return Optional.ofNullable(tokensById.get(id));
    });
    return repository;
  }

  private AuthSessionRepository fakeAuthSessionRepository() {
    AuthSessionRepository repository = mock(AuthSessionRepository.class);
    when(repository.findById(any())).thenAnswer(invocation -> {
      UUID id = invocation.getArgument(0);
      return Optional.ofNullable(sessionsById.get(id));
    });
    return repository;
  }

  private AccessTokenIssuer accessTokenIssuer() {
    JwtProperties jwtProperties = new JwtProperties(
        "osondoson", "test-secret-test-secret-test-secret!!", Duration.ofMinutes(15), Duration.ofSeconds(30));
    return new AccessTokenIssuer(new AccessTokenConfig().jwtEncoder(jwtProperties), jwtProperties);
  }

  private static String hashKey(byte[] tokenHash) {
    return Base64.getEncoder().encodeToString(tokenHash);
  }
}
