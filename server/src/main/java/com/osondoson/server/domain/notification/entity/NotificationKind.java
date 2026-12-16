package com.osondoson.server.domain.notification.entity;

/**
 * 앱의 NotificationKind와 맞춘다. targetId는 종류마다 뜻이 다르다.
 * PICK_OPEN, PICK_RESULT는 날짜(2026-11-04), POLL은 투표 id, EVENT는 일정 id,
 * ANNIVERSARY는 기념일 id, PHOTO는 사진 id, 나머지는 비어 있다.
 */
public enum NotificationKind {
  NEW_MEMBER(NotificationCategory.ALWAYS),
  PICK_OPEN(NotificationCategory.DAILY_PICK),
  PICK_RESULT(NotificationCategory.DAILY_PICK),
  STATUS(NotificationCategory.FAMILY_STATUS),
  REACTION(NotificationCategory.REACTIONS),
  POLL(NotificationCategory.ALWAYS),
  EVENT(NotificationCategory.EVENTS),
  ANNIVERSARY(NotificationCategory.EVENTS),
  PHOTO(NotificationCategory.ALBUM);

  private final NotificationCategory category;

  NotificationKind(NotificationCategory category) {
    this.category = category;
  }

  public NotificationCategory category() {
    return category;
  }
}
