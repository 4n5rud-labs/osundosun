package com.osondoson.server.domain.auth;

import com.osondoson.server.domain.auth.entity.AuthSession;
import com.osondoson.server.domain.auth.entity.RefreshToken;
import com.osondoson.server.domain.auth.entity.SessionRevokeReason;
import com.osondoson.server.domain.auth.repository.AuthSessionRepository;
import com.osondoson.server.domain.auth.repository.RefreshTokenRepository;
import com.osondoson.server.global.error.CustomException;
import com.osondoson.server.global.security.jwt.AccessTokenIssuer;
import com.osondoson.server.global.security.jwt.AccessTokenIssuer.AccessToken;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Base64;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 리프레시 토큰 발급과 교체(rotation).
 * - 토큰은 쓸 때마다 새 토큰으로 바뀌고, 만료 시각은 마지막 사용 시점부터 90일이다.
 * - 이미 교체된 토큰이 다시 오면 탈취로 보고 세션 전체를 끊는다.
 * - 단, 바로 직전 토큰이 교체 후 30초 안에 다시 오면(응답 유실 후 재시도) 새 토큰 쌍을 준다.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class RefreshTokenService {

  static final Duration REFRESH_TOKEN_TTL = Duration.ofDays(90);
  static final Duration REUSE_GRACE_PERIOD = Duration.ofSeconds(30);
  private static final int TOKEN_BYTES = 32;

  private final SecureRandom secureRandom = new SecureRandom();

  private final RefreshTokenRepository refreshTokenRepository;
  private final AuthSessionRepository authSessionRepository;
  private final AccessTokenIssuer accessTokenIssuer;
  private final Clock clock;

  /** 새 세션의 첫 토큰 쌍을 발급한다. AuthService.login이 부른다. */
  @Transactional
  public TokenPair issueTokenPair(AuthSession session) {
    return issueTokenPair(session, Instant.now(clock)).tokenPair();
  }

  // 재사용 감지 시 세션 폐기를 커밋한 뒤 REFRESH_TOKEN_INVALID를 던져야 해서 CustomException으로는 롤백하지 않는다.
  /**
   * 리프레시 토큰을 새 토큰 쌍으로 바꾼다. AuthService.refresh가 부른다.
   * 토큰 행을 FOR UPDATE로 잡는 이유: 앱이 같은 토큰으로 동시에 두 번 갱신하면(화면 두 개가 동시에 401을 받는 경우)
   * 둘 다 교체에 성공해 체인이 갈라질 수 있다. 행 락으로 하나씩 처리하면 두 번째 요청은 30초 재시도 규칙을 탄다.
   * 돌려주는 값은 새 액세스 토큰과 새 리프레시 토큰이다. 실패하면 이유와 관계없이 REFRESH_TOKEN_INVALID 하나로 답한다
   * (만료인지 탈취인지를 알려 주면 공격자에게 힌트가 된다).
   */
  @Transactional(noRollbackFor = CustomException.class)
  public TokenPair refresh(String rawRefreshToken) {
    Instant now = Instant.now(clock);
    RefreshToken presentedToken = refreshTokenRepository.findByTokenHashForUpdate(hash(rawRefreshToken))
        .orElseThrow(RefreshTokenService::invalidRefreshToken);
    AuthSession session = authSessionRepository.findById(presentedToken.getSessionId())
        .orElseThrow(RefreshTokenService::invalidRefreshToken);

    if (session.isRevoked()) {
      throw invalidRefreshToken();
    }
    if (presentedToken.isExpired(now)) {
      throw invalidRefreshToken();
    }
    if (presentedToken.isRotated()) {
      return handleAlreadyRotatedToken(presentedToken, session, now);
    }
    return rotate(presentedToken, session, now);
  }

  /** 로그아웃. 토큰이 이미 없거나 세션이 이미 끊겼으면 아무것도 하지 않는다(여러 번 불러도 같은 결과). */
  @Transactional
  public void revokeSession(UUID userId, String rawRefreshToken) {
    Optional<RefreshToken> refreshToken = refreshTokenRepository.findByTokenHashForUpdate(hash(rawRefreshToken));
    if (refreshToken.isEmpty()) {
      // 이미 정리된 토큰이면 로그아웃할 세션도 없다. 로그아웃은 여러 번 불러도 같은 결과여야 한다.
      return;
    }
    Optional<AuthSession> session = authSessionRepository.findById(refreshToken.get().getSessionId());
    if (session.isEmpty() || session.get().isRevoked()) {
      return;
    }
    if (!session.get().isOwnedBy(userId)) {
      throw invalidRefreshToken();
    }
    session.get().revoke(SessionRevokeReason.LOGOUT, Instant.now(clock));
  }

  /**
   * 이미 교체된 토큰이 다시 왔을 때. 응답 유실 재시도면 새 쌍을 주고, 아니면 탈취로 보고 세션을 끊는다.
   * 세션을 끊는 이유: 진짜 사용자와 공격자 중 누가 최신 토큰을 가졌는지 서버는 알 수 없어서, 둘 다 다시 로그인하게 하는 것이 안전하다.
   */
  private TokenPair handleAlreadyRotatedToken(RefreshToken presentedToken, AuthSession session, Instant now) {
    Optional<RefreshToken> latestToken = findLatestTokenForRetry(presentedToken, now);
    if (latestToken.isPresent()) {
      return rotate(latestToken.get(), session, now);
    }
    log.warn("Refresh token reuse detected. Revoking session {}", session.getId());
    session.revoke(SessionRevokeReason.REFRESH_TOKEN_REUSE, now);
    throw invalidRefreshToken();
  }

  /**
   * 재시도로 인정하는 경우: 교체된 지 30초 이내이고, 이 토큰을 대신한 토큰이 아직 한 번도 안 쓰인 최신 토큰일 때.
   * 그 최신 토큰을 돌려주면 호출한 쪽에서 그것을 교체해 새 쌍을 준다.
   */
  private Optional<RefreshToken> findLatestTokenForRetry(RefreshToken presentedToken, Instant now) {
    if (!presentedToken.isRotatedWithin(REUSE_GRACE_PERIOD, now)) {
      return Optional.empty();
    }
    if (presentedToken.getReplacedBy() == null) {
      return Optional.empty();
    }
    Optional<RefreshToken> replacementToken = refreshTokenRepository.findByIdForUpdate(presentedToken.getReplacedBy());
    if (replacementToken.isEmpty() || replacementToken.get().isRotated()) {
      return Optional.empty();
    }
    return replacementToken;
  }

  /** 현재 토큰을 교체됨으로 표시하고 새 토큰 쌍을 발급한다. replacedBy로 체인을 이어 두어야 재시도 판정을 할 수 있다. */
  private TokenPair rotate(RefreshToken currentToken, AuthSession session, Instant now) {
    IssuedTokens issuedTokens = issueTokenPair(session, now);
    currentToken.rotate(issuedTokens.refreshTokenId(), now);
    session.markUsed(now);
    return issuedTokens.tokenPair();
  }

  /** 리프레시 토큰은 원문을 돌려주고 DB에는 해시만 저장한다. DB가 새어도 토큰을 쓸 수 없게 하려는 것이다. */
  private IssuedTokens issueTokenPair(AuthSession session, Instant now) {
    String rawRefreshToken = generateRawToken();
    RefreshToken refreshToken = RefreshToken.issue(session.getId(), hash(rawRefreshToken), now, REFRESH_TOKEN_TTL);
    refreshTokenRepository.save(refreshToken);

    AccessToken accessToken = accessTokenIssuer.issue(session.getUserId(), now);
    TokenPair tokenPair = new TokenPair(
        accessToken.value(),
        accessToken.expiresAt(),
        rawRefreshToken,
        refreshToken.getExpiresAt());
    return new IssuedTokens(refreshToken.getId(), tokenPair);
  }

  /** 32바이트 난수를 URL 안전 Base64로. JWT가 아닌 불투명 토큰으로 둔 이유: 서버가 항상 DB에서 확인하므로 자체 서명이 필요 없다. */
  private String generateRawToken() {
    byte[] randomBytes = new byte[TOKEN_BYTES];
    secureRandom.nextBytes(randomBytes);
    return Base64.getUrlEncoder().withoutPadding().encodeToString(randomBytes);
  }

  /** SHA-256 해시. 토큰이 충분히 긴 난수라 bcrypt처럼 느린 해시가 필요 없고, 조회 키로 쓰려면 같은 입력에 같은 값이 나와야 한다. */
  static byte[] hash(String rawRefreshToken) {
    try {
      MessageDigest digest = MessageDigest.getInstance("SHA-256");
      return digest.digest(rawRefreshToken.getBytes(StandardCharsets.UTF_8));
    } catch (NoSuchAlgorithmException exception) {
      throw new IllegalStateException("SHA-256 is not available", exception);
    }
  }

  private static CustomException invalidRefreshToken() {
    return new CustomException(AuthErrorCode.REFRESH_TOKEN_INVALID);
  }

  /** 발급한 리프레시 토큰의 id(교체 체인 연결용)와 앱에 돌려줄 토큰 쌍. */
  private record IssuedTokens(UUID refreshTokenId, TokenPair tokenPair) {
  }
}
