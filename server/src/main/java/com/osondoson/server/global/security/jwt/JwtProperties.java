package com.osondoson.server.global.security.jwt;

import java.nio.charset.StandardCharsets;
import java.time.Duration;
import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * auth.jwt.* 설정. secret은 JWT_SECRET 환경변수에서 들어오고 git에는 넣지 않는다.
 * 짧은 키로 서버가 뜨는 것을 막으려고 생성자에서 길이를 검사한다(서버가 아예 시작하지 않는 편이 약한 키로 도는 것보다 낫다).
 */
@ConfigurationProperties("auth.jwt")
public record JwtProperties(
    String issuer,
    String secret,
    Duration accessTokenTtl,
    Duration clockSkew
) {

  // HS256은 256비트(32바이트) 이상의 키가 필요하다.
  private static final int MINIMUM_SECRET_BYTES = 32;

  public JwtProperties {
    if (secret == null || secret.getBytes(StandardCharsets.UTF_8).length < MINIMUM_SECRET_BYTES) {
      throw new IllegalStateException(
          "JWT_SECRET 환경변수가 없거나 32바이트보다 짧습니다. 32바이트 이상의 랜덤 값을 설정해 주세요.");
    }
  }

  /** HMAC 키로 쓸 바이트. 인코더와 디코더가 같은 바이트를 쓰도록 이 메서드 하나로만 꺼낸다. */
  public byte[] secretBytes() {
    return secret.getBytes(StandardCharsets.UTF_8);
  }
}
