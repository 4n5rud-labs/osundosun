package com.osondoson.server.domain.notification.push;

import com.nimbusds.jose.JOSEException;
import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.RSASSASigner;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;
import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.KeyFactory;
import java.security.interfaces.RSAPrivateKey;
import java.security.spec.PKCS8EncodedKeySpec;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Base64;
import java.util.Date;
import java.util.Map;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * FCM HTTP v1. 서비스 계정 키로 구글 OAuth 액세스 토큰(1시간)을 받아 두고 돌려 쓴다.
 * Firebase Admin SDK는 의존성이 커서 쓰지 않고, 이미 있는 nimbus(JWT 서명)와 JDK HttpClient만 쓴다.
 */
@Slf4j
@Component
@ConditionalOnProperty(name = "push.type", havingValue = "fcm", matchIfMissing = true)
public class FcmPushSender implements PushSender {

  private static final String SCOPE = "https://www.googleapis.com/auth/firebase.messaging";
  private static final Duration TOKEN_LIFETIME = Duration.ofHours(1);
  private static final Duration TOKEN_REFRESH_MARGIN = Duration.ofMinutes(5);
  private static final Duration TIMEOUT = Duration.ofSeconds(10);

  private final JsonMapper json = JsonMapper.builder().build();
  private final HttpClient http = HttpClient.newBuilder().connectTimeout(TIMEOUT).build();
  private final Clock clock;
  private final String projectId;
  private final String clientEmail;
  private final String tokenUri;
  private final RSAPrivateKey privateKey;

  private String accessToken;
  private Instant accessTokenExpiresAt = Instant.EPOCH;

  public FcmPushSender(PushProperties properties, Clock clock) {
    this.clock = clock;
    String encoded = properties.fcmServiceAccountBase64();
    if (encoded == null || encoded.isBlank()) {
      throw new IllegalStateException(
          "FCM_SERVICE_ACCOUNT_BASE64 환경변수가 없습니다. 푸시를 끄려면 PUSH_TYPE=log로 두세요.");
    }
    JsonNode account = json.readTree(Base64.getDecoder().decode(encoded.strip()));
    this.projectId = account.path("project_id").asString();
    this.clientEmail = account.path("client_email").asString();
    this.tokenUri = account.path("token_uri").asString("https://oauth2.googleapis.com/token");
    this.privateKey = parsePrivateKey(account.path("private_key").asString());
    if (projectId.isBlank() || clientEmail.isBlank()) {
      throw new IllegalStateException("FCM 서비스 계정 JSON에 project_id나 client_email이 없습니다.");
    }
  }

  /** PushDispatcher가 기기마다 부른다. 401이면 액세스 토큰이 무효로 된 것이라 한 번만 새로 받아 다시 보낸다. 네트워크 실패는 RETRY(다음 돌 때 다시). */
  @Override
  public Result send(String token, PushMessage message) {
    try {
      HttpResponse<String> response = post(token, message, accessToken());
      if (response.statusCode() == 401) {
        accessTokenExpiresAt = Instant.EPOCH;
        response = post(token, message, accessToken());
      }
      return resultOf(response);
    } catch (IOException exception) {
      log.warn("FCM에 보내지 못했습니다. 다시 보냅니다.", exception);
      return Result.RETRY;
    } catch (InterruptedException exception) {
      Thread.currentThread().interrupt();
      return Result.RETRY;
    }
  }

  /** FCM v1 messages:send 요청. android 우선순위를 HIGH로 둬서 절전 중인 폰에도 바로 뜨게 한다. */
  private HttpResponse<String> post(String token, PushMessage message, String bearer)
      throws IOException, InterruptedException {
    Map<String, Object> notification = Map.of("title", nullToEmpty(message.title()), "body", nullToEmpty(message.body()));
    Map<String, Object> body = Map.of("message", Map.of(
        "token", token,
        "notification", notification,
        "data", message.data(),
        "android", Map.of("priority", "HIGH"),
        "apns", Map.of("payload", Map.of("aps", Map.of("sound", "default")))));
    HttpRequest request = HttpRequest.newBuilder()
        .uri(URI.create("https://fcm.googleapis.com/v1/projects/" + projectId + "/messages:send"))
        .timeout(TIMEOUT)
        .header("Authorization", "Bearer " + bearer)
        .header("Content-Type", "application/json; charset=UTF-8")
        .POST(HttpRequest.BodyPublishers.ofString(json.writeValueAsString(body)))
        .build();
    return http.send(request, HttpResponse.BodyHandlers.ofString());
  }

  /** 404 UNREGISTERED와 400 INVALID_ARGUMENT(토큰 모양이 틀림)는 토큰을 버린다. 429와 5xx는 다시 보낸다. */
  private Result resultOf(HttpResponse<String> response) {
    int status = response.statusCode();
    if (status >= 200 && status < 300) {
      return Result.SENT;
    }
    String body = response.body();
    if (status == 404 || (status == 400 && body.contains("INVALID_ARGUMENT"))) {
      return Result.INVALID_TOKEN;
    }
    log.warn("FCM이 거절했습니다. status={} body={}", status, body);
    return Result.RETRY;
  }

  /** 구글 OAuth 액세스 토큰. 만료 5분 전까지는 들고 있던 것을 쓴다. synchronized는 스케줄러 스레드와 겹쳐도 토큰을 두 번 받지 않게 하려는 것이다. */
  private synchronized String accessToken() throws IOException, InterruptedException {
    Instant now = Instant.now(clock);
    if (accessToken != null && now.isBefore(accessTokenExpiresAt.minus(TOKEN_REFRESH_MARGIN))) {
      return accessToken;
    }
    String assertion = signAssertion(now);
    String form = "grant_type=" + URLEncoder.encode("urn:ietf:params:oauth:grant-type:jwt-bearer", StandardCharsets.UTF_8)
        + "&assertion=" + URLEncoder.encode(assertion, StandardCharsets.UTF_8);
    HttpRequest request = HttpRequest.newBuilder()
        .uri(URI.create(tokenUri))
        .timeout(TIMEOUT)
        .header("Content-Type", "application/x-www-form-urlencoded")
        .POST(HttpRequest.BodyPublishers.ofString(form))
        .build();
    HttpResponse<String> response = http.send(request, HttpResponse.BodyHandlers.ofString());
    if (response.statusCode() != 200) {
      throw new IOException("구글 액세스 토큰을 받지 못했습니다. status=" + response.statusCode());
    }
    JsonNode token = json.readTree(response.body());
    accessToken = token.path("access_token").asString();
    accessTokenExpiresAt = now.plusSeconds(token.path("expires_in").asLong(TOKEN_LIFETIME.toSeconds()));
    return accessToken;
  }

  /** 서비스 계정 키로 서명한 JWT(구글 OAuth의 jwt-bearer 방식). 이것을 액세스 토큰과 바꾼다. */
  private String signAssertion(Instant now) {
    JWTClaimsSet claimsSet = new JWTClaimsSet.Builder()
        .issuer(clientEmail)
        .audience(tokenUri)
        .claim("scope", SCOPE)
        .issueTime(Date.from(now))
        .expirationTime(Date.from(now.plus(TOKEN_LIFETIME)))
        .build();
    SignedJWT jwt = new SignedJWT(new JWSHeader(JWSAlgorithm.RS256), claimsSet);
    try {
      jwt.sign(new RSASSASigner(privateKey));
    } catch (JOSEException exception) {
      throw new IllegalStateException("FCM 서비스 계정 키로 서명하지 못했습니다.", exception);
    }
    return jwt.serialize();
  }

  /** 서비스 계정 JSON의 PEM 키를 읽는다. 잘못되면 서버가 켜질 때 바로 실패하게 한다(운영 중에야 푸시가 안 가는 것을 알게 되지 않게). */
  private static RSAPrivateKey parsePrivateKey(String pem) {
    String base64 = pem.replace("-----BEGIN PRIVATE KEY-----", "")
        .replace("-----END PRIVATE KEY-----", "")
        .replaceAll("\\s", "");
    try {
      return (RSAPrivateKey) KeyFactory.getInstance("RSA")
          .generatePrivate(new PKCS8EncodedKeySpec(Base64.getDecoder().decode(base64)));
    } catch (GeneralSecurityException | IllegalArgumentException exception) {
      throw new IllegalStateException("FCM 서비스 계정 JSON의 private_key를 읽지 못했습니다.", exception);
    }
  }

  private static String nullToEmpty(String value) {
    if (value == null) {
      return "";
    }
    return value;
  }
}
