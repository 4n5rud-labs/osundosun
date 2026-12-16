package com.osondoson.server.domain.memo.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * 가족 메모 한 장. 본문은 MemoCipher가 암호화한 바이트로만 들고 있다.
 * 가족 누구나 고칠 수 있다(현관 비밀번호가 바뀌면 아는 사람이 고치는 쓰임새).
 */
@Entity
@Table(name = "memo")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Memo extends UuidEntity {

  public static final int TITLE_MAX_LENGTH = 30;
  public static final int CONTENT_MAX_LENGTH = 2_000;

  @Column(nullable = false)
  private UUID familyId;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 10)
  private MemoCategory category;

  @Column(nullable = false, length = TITLE_MAX_LENGTH)
  private String title;

  @Column(nullable = false)
  private byte[] contentCipher;

  @Column(nullable = false)
  private boolean locked;

  @Column(nullable = false)
  private UUID createdBy;

  @Column(nullable = false)
  private UUID updatedBy;

  @Column(nullable = false)
  private Instant createdAt;

  @Column(nullable = false)
  private Instant updatedAt;

  /** 빈 메모. id가 먼저 있어야 암호화 AAD를 만들 수 있어서, 만들고 나서 write로 내용을 채운다. */
  public static Memo create(UUID familyId, UUID userId, Instant now) {
    Memo memo = new Memo();
    memo.familyId = familyId;
    memo.createdBy = userId;
    memo.createdAt = now;
    return memo;
  }

  /** 내용을 바꾼다. 본문은 이미 암호화된 바이트로 받는다(엔티티가 키를 모르게). */
  public void write(
      MemoCategory category, String title, byte[] contentCipher, boolean locked, UUID userId, Instant now) {
    this.category = category;
    this.title = title;
    this.contentCipher = contentCipher;
    this.locked = locked;
    this.updatedBy = userId;
    this.updatedAt = now;
  }

  /** 암호문에 묶는 AAD. 메모 id를 써서 다른 메모로 옮겨 붙인 암호문은 풀리지 않는다. */
  public byte[] associatedData() {
    return getId().toString().getBytes(java.nio.charset.StandardCharsets.UTF_8);
  }
}
