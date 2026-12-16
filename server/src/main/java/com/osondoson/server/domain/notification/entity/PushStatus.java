package com.osondoson.server.domain.notification.entity;

/** 푸시 상태. PENDING → SENDING → SENT, 또는 SKIPPED, FAILED. */
public enum PushStatus {
  PENDING,
  /** 보내는 쪽이 집어 간 상태. 서버가 중간에 꺼지면 5분 뒤 다시 PENDING처럼 집힌다. */
  SENDING,
  SENT,
  /** 설정이 꺼져 있거나, 조용한 시간이거나, 기기가 없어서 보내지 않았다. 알림함에는 있다. */
  SKIPPED,
  FAILED
}
