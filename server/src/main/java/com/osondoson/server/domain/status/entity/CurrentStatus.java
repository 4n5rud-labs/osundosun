package com.osondoson.server.domain.status.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * 한 사람의 지금 상태. 사람마다 한 줄이라 userId가 곧 PK다.
 * 유지 시간이 지나면 줄은 남지만 읽을 때 빈 상태로 본다.
 */
@Entity
@Table(name = "current_status")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class CurrentStatus {

  public static final int NOTE_MAX_LENGTH = 40;

  @Id
  private UUID userId;

  @Enumerated(EnumType.STRING)
  @Column(length = 20)
  private StatusOption activity;

  @Enumerated(EnumType.STRING)
  @Column(length = 20)
  private StatusOption mood;

  @Enumerated(EnumType.STRING)
  @Column(length = 20)
  private StatusOption contact;

  @Column(length = NOTE_MAX_LENGTH)
  private String note;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 15)
  private StatusDuration duration;

  /** UNTIL_CHANGED면 비어 있다. */
  private Instant expiresAt;

  @Column(nullable = false)
  private Instant updatedAt;

  /** 처음 상태를 정하는 사람의 빈 줄. StatusService.updateMyStatus가 줄이 없을 때 만든다. */
  public static CurrentStatus of(UUID userId) {
    CurrentStatus status = new CurrentStatus();
    status.userId = userId;
    return status;
  }

  /** 묶음마다 하나씩이라는 검사는 서비스가 먼저 한다. */
  public void change(
      List<StatusOption> options, String note, StatusDuration duration, Instant expiresAt, Instant now) {
    this.activity = null;
    this.mood = null;
    this.contact = null;
    for (StatusOption option : options) {
      if (option.group() == StatusGroup.ACTIVITY) {
        this.activity = option;
      } else if (option.group() == StatusGroup.MOOD) {
        this.mood = option;
      } else {
        this.contact = option;
      }
    }
    this.note = note;
    this.duration = duration;
    this.expiresAt = expiresAt;
    this.updatedAt = now;
  }

  /** 유지 시간이 지났는지. 지난 줄을 지우는 작업 없이 읽을 때 빈 상태로 보여 준다. */
  public boolean isExpired(Instant now) {
    return expiresAt != null && !now.isBefore(expiresAt);
  }

  /** 지금 하는 일, 기분, 연락 순서. 앱은 첫 번째를 홈 한 줄 요약에 쓴다. */
  public List<StatusOption> options() {
    List<StatusOption> options = new ArrayList<>();
    if (activity != null) {
      options.add(activity);
    }
    if (mood != null) {
      options.add(mood);
    }
    if (contact != null) {
      options.add(contact);
    }
    return options;
  }
}
