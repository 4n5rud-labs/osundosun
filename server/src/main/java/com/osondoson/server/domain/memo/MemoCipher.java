package com.osondoson.server.domain.memo;

import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.SecureRandom;
import javax.crypto.Cipher;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.SecretKeySpec;
import org.springframework.stereotype.Component;

/**
 * 메모 본문을 AES-256-GCM으로 암호화한다. 저장 형식은 [IV 12바이트][암호문과 태그]다.
 * DB 백업이나 덤프가 새어도 현관 비밀번호 같은 내용이 그대로 보이지 않게 하려는 것이다.
 * 메모 id를 AAD로 묶어서, 다른 메모의 암호문을 옮겨 붙이면 풀리지 않는다.
 */
@Component
public class MemoCipher {

  private static final String TRANSFORMATION = "AES/GCM/NoPadding";
  private static final int IV_BYTES = 12;
  private static final int TAG_BITS = 128;

  private final SecretKey key;
  private final SecureRandom random = new SecureRandom();

  public MemoCipher(MemoProperties properties) {
    this.key = new SecretKeySpec(properties.keyBytes(), "AES");
  }

  /**
   * 본문을 암호화해 [IV][암호문과 태그] 바이트를 돌려준다. MemoService.write가 부른다.
   * IV를 매번 새 난수로 만드는 이유: GCM은 같은 키와 IV를 두 번 쓰면 암호가 깨진다.
   */
  public byte[] encrypt(String plain, byte[] associatedData) {
    byte[] iv = new byte[IV_BYTES];
    random.nextBytes(iv);
    try {
      Cipher cipher = Cipher.getInstance(TRANSFORMATION);
      cipher.init(Cipher.ENCRYPT_MODE, key, new GCMParameterSpec(TAG_BITS, iv));
      cipher.updateAAD(associatedData);
      byte[] encrypted = cipher.doFinal(plain.getBytes(StandardCharsets.UTF_8));
      return ByteBuffer.allocate(IV_BYTES + encrypted.length).put(iv).put(encrypted).array();
    } catch (GeneralSecurityException exception) {
      throw new IllegalStateException("메모를 암호화하지 못했습니다.", exception);
    }
  }

  /** 저장된 바이트를 풀어 본문을 돌려준다. 키가 바뀌었거나 다른 메모의 암호문이면 태그 검증에 실패해 예외가 난다. */
  public String decrypt(byte[] stored, byte[] associatedData) {
    try {
      Cipher cipher = Cipher.getInstance(TRANSFORMATION);
      cipher.init(Cipher.DECRYPT_MODE, key, new GCMParameterSpec(TAG_BITS, stored, 0, IV_BYTES));
      cipher.updateAAD(associatedData);
      byte[] plain = cipher.doFinal(stored, IV_BYTES, stored.length - IV_BYTES);
      return new String(plain, StandardCharsets.UTF_8);
    } catch (GeneralSecurityException exception) {
      throw new IllegalStateException("메모를 풀지 못했습니다. 암호화 키가 바뀌었는지 확인해 주세요.", exception);
    }
  }
}
