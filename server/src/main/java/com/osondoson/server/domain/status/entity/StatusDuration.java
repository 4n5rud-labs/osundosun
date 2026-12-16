package com.osondoson.server.domain.status.entity;

/** 상태 유지 시간. ONE_HOUR: 1시간 뒤 사라짐. UNTIL_CHANGED: 다음에 바꿀 때까지. */
public enum StatusDuration {
  ONE_HOUR,
  /** 가족 기본 시간대로 오늘 자정까지. */
  TODAY,
  UNTIL_CHANGED
}
