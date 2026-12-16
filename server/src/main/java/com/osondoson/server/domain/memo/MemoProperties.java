package com.osondoson.server.domain.memo;

import java.util.Base64;
import org.springframework.boot.context.properties.ConfigurationProperties;

/** 메모 본문 암호화 키. MEMO_ENCRYPTION_KEY에 32바이트 랜덤 값을 Base64로 넣는다. */
@ConfigurationProperties("memo")
public record MemoProperties(String encryptionKey) {

  private static final int KEY_BYTES = 32;

  public MemoProperties {
    if (encryptionKey == null || encryptionKey.isBlank()) {
      throw new IllegalStateException(
          "MEMO_ENCRYPTION_KEY 환경변수가 없습니다. openssl rand -base64 32 로 만든 값을 넣어 주세요.");
    }
    byte[] decoded;
    try {
      decoded = Base64.getDecoder().decode(encryptionKey.strip());
    } catch (IllegalArgumentException exception) {
      throw new IllegalStateException("MEMO_ENCRYPTION_KEY가 Base64가 아닙니다.", exception);
    }
    if (decoded.length != KEY_BYTES) {
      throw new IllegalStateException("MEMO_ENCRYPTION_KEY는 Base64로 쓴 32바이트여야 합니다.");
    }
  }

  /** AES 키 바이트. 생성자에서 길이를 이미 검사했으므로 여기서는 풀기만 한다. */
  public byte[] keyBytes() {
    return Base64.getDecoder().decode(encryptionKey.strip());
  }
}
