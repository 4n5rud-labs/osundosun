package com.osondoson.server.domain.dailypick.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 운영자가 넣는 질문. 앱이나 API로는 만들지 않아서 읽기만 한다. 질문 추가는 새 Flyway 파일(V11 등)로 하고, 내릴 때는 지우지 않고 active=false로 바꾼다. */
@Entity
@Table(name = "pick_question")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class PickQuestion {

  @Id
  private UUID id;

  @Column(nullable = false, length = 60)
  private String body;

  @Column(nullable = false)
  private boolean active;

  @Column(nullable = false)
  private Instant createdAt;
}
