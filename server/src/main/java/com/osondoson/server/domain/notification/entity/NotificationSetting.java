package com.osondoson.server.domain.notification.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.PostLoad;
import jakarta.persistence.PostPersist;
import jakarta.persistence.Table;
import jakarta.persistence.Transient;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.springframework.data.domain.Persistable;

/**
 * 사람마다 한 줄. 줄이 없으면 defaults()와 같다.
 * 기본 키가 user_id(직접 넣는 값)라 Spring Data가 새 줄인지 모른다. Persistable로 알려 주지 않으면 save가 merge(SELECT 후 INSERT)로 돈다.
 */
@Entity
@Table(name = "notification_setting")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class NotificationSetting implements Persistable<UUID> {

  @Id
  private UUID userId;

  @Column(nullable = false)
  private boolean dailyPick;

  @Column(nullable = false)
  private boolean familyStatus;

  @Column(nullable = false)
  private boolean reactions;

  @Column(nullable = false)
  private boolean events;

  @Column(nullable = false)
  private boolean album;

  @Column(nullable = false)
  private boolean quietEnabled;

  @Column(nullable = false)
  private short quietStart;

  @Column(nullable = false)
  private short quietEnd;

  @Column(nullable = false)
  private Instant updatedAt;

  @Transient
  private boolean isNew = true;

  /** 기본값: 모두 켜짐, 조용한 시간 22시부터 7시. 저장 전 엔티티라 isNew가 true다. */
  public static NotificationSetting defaults(UUID userId) {
    NotificationSetting setting = new NotificationSetting();
    setting.userId = userId;
    setting.dailyPick = true;
    setting.familyStatus = true;
    setting.reactions = true;
    setting.events = true;
    setting.album = true;
    setting.quietEnabled = true;
    setting.quietStart = 22;
    setting.quietEnd = 7;
    setting.updatedAt = Instant.EPOCH;
    return setting;
  }

  /** 설정 화면 값으로 통째로 바꾼다. */
  public void change(
      boolean dailyPick, boolean familyStatus, boolean reactions, boolean events, boolean album,
      boolean quietEnabled, int quietStart, int quietEnd, Instant now) {
    this.dailyPick = dailyPick;
    this.familyStatus = familyStatus;
    this.reactions = reactions;
    this.events = events;
    this.album = album;
    this.quietEnabled = quietEnabled;
    this.quietStart = (short) quietStart;
    this.quietEnd = (short) quietEnd;
    this.updatedAt = now;
  }

  /** 이 분류의 푸시를 받는지. ALWAYS(가족이 들어옴, 투표)는 끌 수 없다. */
  public boolean allows(NotificationCategory category) {
    return switch (category) {
      case DAILY_PICK -> dailyPick;
      case FAMILY_STATUS -> familyStatus;
      case REACTIONS -> reactions;
      case EVENTS -> events;
      case ALBUM -> album;
      case ALWAYS -> true;
    };
  }

  /** 22시부터 7시처럼 자정을 넘는 구간도 된다. 시작과 끝이 같으면 조용한 시간이 없다. */
  public boolean isQuietAt(int hour) {
    if (!quietEnabled || quietStart == quietEnd) {
      return false;
    }
    if (quietStart < quietEnd) {
      return hour >= quietStart && hour < quietEnd;
    }
    return hour >= quietStart || hour < quietEnd;
  }

  @Override
  public UUID getId() {
    return userId;
  }

  @Override
  public boolean isNew() {
    return isNew;
  }

  /** 읽어 오거나 저장한 뒤에는 새 줄이 아니다. */
  @PostPersist
  @PostLoad
  void markNotNew() {
    this.isNew = false;
  }
}
