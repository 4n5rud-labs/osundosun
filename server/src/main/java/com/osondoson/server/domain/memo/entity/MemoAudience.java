package com.osondoson.server.domain.memo.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 메모를 볼 사람 한 명. 한 줄도 없으면 가족 모두가 본다. */
@Entity
@Table(name = "memo_audience")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class MemoAudience extends UuidEntity {

  @Column(nullable = false)
  private UUID memoId;

  @Column(nullable = false)
  private UUID userId;

  /** 볼 사람 한 줄. */
  public static MemoAudience of(UUID memoId, UUID userId) {
    MemoAudience audience = new MemoAudience();
    audience.memoId = memoId;
    audience.userId = userId;
    return audience;
  }
}
