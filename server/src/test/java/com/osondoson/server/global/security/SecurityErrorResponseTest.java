package com.osondoson.server.global.security;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.osondoson.server.domain.app.AppReleaseProperties;
import com.osondoson.server.domain.auth.AuthController;
import com.osondoson.server.domain.auth.AuthService;
import com.osondoson.server.domain.auth.TokenPair;
import com.osondoson.server.domain.family.InviteLinkController;
import com.osondoson.server.domain.family.InviteProperties;
import com.osondoson.server.domain.user.UserController;
import com.osondoson.server.domain.user.UserService;
import com.osondoson.server.domain.user.UserStatusCache;
import com.osondoson.server.domain.user.dto.MeResponse;
import com.osondoson.server.domain.user.entity.UserStatus;
import com.osondoson.server.global.config.ClockConfig;
import com.osondoson.server.global.security.jwt.AccessTokenConfig;
import com.osondoson.server.global.security.jwt.AccessTokenIssuer;
import com.osondoson.server.global.security.jwt.JwtProperties;
import java.time.Duration;
import java.time.Instant;
import java.util.UUID;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

/**
 * 401/403/400 응답이 원인마다 다른 code의 ProblemDetail로 내려가는지 확인한다.
 */
@WebMvcTest(
    controllers = {UserController.class, AuthController.class, InviteLinkController.class},
    properties = "auth.jwt.secret=test-secret-test-secret-test-secret!!")
@Import({
    SecurityConfig.class,
    AccessTokenConfig.class,
    AccessTokenIssuer.class,
    ProblemDetailAuthenticationEntryPoint.class,
    ProblemDetailAccessDeniedHandler.class,
    ClockConfig.class})
@EnableConfigurationProperties({JwtProperties.class, InviteProperties.class, AppReleaseProperties.class})
class SecurityErrorResponseTest {

  private static final String PROBLEM_JSON = "application/problem+json";

  @Autowired
  private MockMvc mockMvc;

  @Autowired
  private AccessTokenIssuer accessTokenIssuer;

  @MockitoBean
  private UserService userService;

  @MockitoBean
  private com.osondoson.server.domain.user.WithdrawalService withdrawalService;

  @MockitoBean
  private AuthService authService;

  @MockitoBean
  private UserStatusCache userStatusCache;

  private final UUID userId = UUID.randomUUID();

  @BeforeEach
  void setUp() {
    when(userStatusCache.findStatus(userId)).thenReturn(UserStatus.ACTIVE);
    when(userService.getMe(userId)).thenReturn(new MeResponse(userId, "엄마", UserStatus.ACTIVE, com.osondoson.server.domain.user.entity.MascotColor.MINT, false));
  }

  @Test
  void validTokenIsAccepted() throws Exception {
    mockMvc.perform(get("/api/v1/me").header(HttpHeaders.AUTHORIZATION, bearer(validToken())))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.name").value("엄마"));
  }

  /** 초대 안내 페이지와 App Links 확인 파일은 앱이 없는 사람과 안드로이드가 토큰 없이 연다. */
  @Test
  void inviteLandingAndAssetLinksNeedNoToken() throws Exception {
    mockMvc.perform(get("/i/AAAAAAAAAAAAAAAAAAAAAA"))
        .andExpect(status().isOk())
        .andExpect(content().contentTypeCompatibleWith(MediaType.TEXT_HTML));
    mockMvc.perform(get("/.well-known/assetlinks.json"))
        .andExpect(status().isOk());
    // 이상한 토큰이 붙어 와도 공개 경로에서는 무시하고 열린다.
    mockMvc.perform(get("/.well-known/assetlinks.json").header(HttpHeaders.AUTHORIZATION, "Bearer broken"))
        .andExpect(status().isOk());
  }

  @Test
  void missingTokenReturnsAuthRequired() throws Exception {
    mockMvc.perform(get("/api/v1/me"))
        .andExpect(status().isUnauthorized())
        .andExpect(content().contentTypeCompatibleWith(PROBLEM_JSON))
        .andExpect(jsonPath("$.code").value("AUTH_REQUIRED"))
        .andExpect(jsonPath("$.status").value(401));
  }

  @Test
  void expiredTokenReturnsTokenExpired() throws Exception {
    Instant issuedTwoHoursAgo = Instant.now().minus(Duration.ofHours(2));
    String expiredToken = accessTokenIssuer.issue(userId, issuedTwoHoursAgo).value();

    mockMvc.perform(get("/api/v1/me").header(HttpHeaders.AUTHORIZATION, bearer(expiredToken)))
        .andExpect(status().isUnauthorized())
        .andExpect(content().contentTypeCompatibleWith(PROBLEM_JSON))
        .andExpect(jsonPath("$.code").value("TOKEN_EXPIRED"));
  }

  @Test
  void tokenSignedWithAnotherSecretReturnsTokenInvalid() throws Exception {
    JwtProperties attackerProperties = new JwtProperties(
        "osondoson", "attacker-secret-attacker-secret-attacker", Duration.ofMinutes(15), Duration.ofSeconds(30));
    AccessTokenIssuer attackerIssuer =
        new AccessTokenIssuer(new AccessTokenConfig().jwtEncoder(attackerProperties), attackerProperties);
    String forgedToken = attackerIssuer.issue(userId, Instant.now()).value();

    mockMvc.perform(get("/api/v1/me").header(HttpHeaders.AUTHORIZATION, bearer(forgedToken)))
        .andExpect(status().isUnauthorized())
        .andExpect(jsonPath("$.code").value("TOKEN_INVALID"));
  }

  @Test
  void malformedTokenReturnsTokenInvalid() throws Exception {
    mockMvc.perform(get("/api/v1/me").header(HttpHeaders.AUTHORIZATION, bearer("not-a-jwt")))
        .andExpect(status().isUnauthorized())
        .andExpect(jsonPath("$.code").value("TOKEN_INVALID"));
  }

  @Test
  void disabledUserReturnsAccountDisabled() throws Exception {
    when(userStatusCache.findStatus(userId)).thenReturn(UserStatus.DISABLED);

    mockMvc.perform(get("/api/v1/me").header(HttpHeaders.AUTHORIZATION, bearer(validToken())))
        .andExpect(status().isForbidden())
        .andExpect(content().contentTypeCompatibleWith(PROBLEM_JSON))
        .andExpect(jsonPath("$.code").value("ACCOUNT_DISABLED"));
  }

  @Test
  void refreshIgnoresExpiredAccessTokenHeader() throws Exception {
    String expiredToken = accessTokenIssuer.issue(userId, Instant.now().minus(Duration.ofHours(2))).value();
    Instant now = Instant.now();
    when(authService.refresh(eq("refresh-token")))
        .thenReturn(new TokenPair("new-access", now, "new-refresh", now));

    mockMvc.perform(post("/api/v1/auth/refresh")
            .header(HttpHeaders.AUTHORIZATION, bearer(expiredToken))
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"refreshToken\":\"refresh-token\"}"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.refreshToken").value("new-refresh"));
  }

  @Test
  void unknownProviderReturnsProviderUnsupported() throws Exception {
    mockMvc.perform(post("/api/v1/auth/login/naver")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"idToken\":\"token\",\"deviceId\":\"device-1\"}"))
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("PROVIDER_UNSUPPORTED"));
  }

  @Test
  void invalidBodyReturnsFieldErrors() throws Exception {
    mockMvc.perform(post("/api/v1/auth/login/google")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"idToken\":\"\"}"))
        .andExpect(status().isBadRequest())
        .andExpect(content().contentTypeCompatibleWith(PROBLEM_JSON))
        .andExpect(jsonPath("$.code").value("INVALID_INPUT"))
        .andExpect(jsonPath("$.errors.length()").value(2));
  }

  @Test
  void brokenJsonReturnsInvalidInput() throws Exception {
    mockMvc.perform(post("/api/v1/auth/refresh")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{broken"))
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("INVALID_INPUT"));
  }

  @Test
  void unexpectedExceptionReturnsInternalError() throws Exception {
    when(userService.getMe(any())).thenThrow(new IllegalStateException("boom"));

    mockMvc.perform(get("/api/v1/me").header(HttpHeaders.AUTHORIZATION, bearer(validToken())))
        .andExpect(status().isInternalServerError())
        .andExpect(jsonPath("$.code").value("INTERNAL_ERROR"));
  }

  private String validToken() {
    return accessTokenIssuer.issue(userId, Instant.now()).value();
  }

  private static String bearer(String token) {
    return "Bearer " + token;
  }
}
