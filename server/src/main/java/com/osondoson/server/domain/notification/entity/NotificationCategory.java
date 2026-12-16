package com.osondoson.server.domain.notification.entity;

/** 알림 설정 화면의 켜고 끄는 줄. ALWAYS는 끌 수 없다(가족이 들어옴, 투표). */
public enum NotificationCategory {
  DAILY_PICK,
  FAMILY_STATUS,
  REACTIONS,
  EVENTS,
  ALBUM,
  ALWAYS
}
