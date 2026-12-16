package com.osondoson.server.domain.notification.entity;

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
 * 알림함의 한 줄이자 푸시 보낼 일감(트랜잭셔널 아웃박스). pushStatus가 PENDING인 줄을 PushDispatcher가 집어 간다.
 * 알림함과 보낼 큐를 한 테이블에 둔 이유: 따로 두면 두 줄을 같이 써야 하고, 가족 앱 규모에서는 테이블 하나로 충분하다.
 */
@Entity
@Table(name = "notification")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Notification extends UuidEntity {

  public static final int TITLE_MAX_LENGTH = 120;
  public static final int DETAIL_MAX_LENGTH = 200;
  public static final int MAX_PUSH_ATTEMPTS = 3;

  @Column(nullable = false)
  private UUID recipientId;

  @Column(nullable = false)
  private UUID familyId;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 20)
  private NotificationKind kind;

  @Column(nullable = false, length = TITLE_MAX_LENGTH)
  private String title;

  @Column(length = DETAIL_MAX_LENGTH)
  private String detail;

  private UUID actorId;

  @Column(length = 64)
  private String targetId;

  @Column(nullable = false)
  private Instant createdAt;

  private Instant readAt;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 10)
  private PushStatus pushStatus;

  @Column(nullable = false)
  private short pushAttempts;

  private Instant pushClaimedAt;

  /** 새 알림. push가 false면 처음부터 SKIPPED라 알림함에만 남는다. 제목과 내용은 컬럼 길이에 맞게 자른다(호칭이 길어도 저장이 실패하지 않게). */
  public static Notification create(
      UUID recipientId, UUID familyId, NotificationKind kind, String title, String detail,
      UUID actorId, String targetId, boolean push, Instant now) {
    Notification notification = new Notification();
    notification.recipientId = recipientId;
    notification.familyId = familyId;
    notification.kind = kind;
    notification.title = cut(title, TITLE_MAX_LENGTH);
    notification.detail = detail == null ? null : cut(detail, DETAIL_MAX_LENGTH);
    notification.actorId = actorId;
    notification.targetId = targetId;
    notification.createdAt = now;
    notification.pushStatus = push ? PushStatus.PENDING : PushStatus.SKIPPED;
    return notification;
  }

  /** 푸시를 이미 보냈거나 보내는 중이다. Notifier.mergeRecent가 다시 울리지 않게 하는 데 쓴다. */
  public boolean isPushStarted() {
    return pushStatus == PushStatus.SENT || pushStatus == PushStatus.SENDING;
  }

  /** 아직 안 읽었는지. */
  public boolean isUnread() {
    return readAt == null;
  }

  /** PushDispatcher가 기기 하나라도 받았을 때. */
  public void pushed() {
    this.pushStatus = PushStatus.SENT;
  }

  /** 보낼 기기가 없을 때(로그인한 폰이 없거나 토큰이 다 죽음). */
  public void skipPush() {
    this.pushStatus = PushStatus.SKIPPED;
  }

  /** 잠깐의 실패. 다시 보낼 수 있으면 PENDING으로 돌리고, 세 번 실패하면 FAILED로 그만둔다(죽은 줄을 끝없이 다시 집지 않게). */
  public void pushFailed() {
    this.pushAttempts++;
    if (pushAttempts >= MAX_PUSH_ATTEMPTS) {
      this.pushStatus = PushStatus.FAILED;
      return;
    }
    this.pushStatus = PushStatus.PENDING;
  }

  /**
   * 집었지만 이번 실행 시간 안에 못 보낸 줄을 PENDING으로 되돌린다. 실패가 아니므로 시도 횟수를 올리지 않는다.
   * PushDispatcher가 한 번 실행에 쓸 시간(SEND_BUDGET)을 넘겼을 때 부른다. 다음 실행(5초 뒤)이 다시 집는다.
   */
  public void releasePush() {
    this.pushStatus = PushStatus.PENDING;
  }

  /** max자를 넘으면 잘라서 말줄임표를 붙인다. */
  private static String cut(String value, int max) {
    if (value.length() <= max) {
      return value;
    }
    return value.substring(0, max - 1) + "…";
  }
}
