package com.osondoson.server.domain.status.entity;

/** 상태 묶음. current_status 테이블에 묶음마다 칸이 하나씩 있다(activity, mood, contact). */
public enum StatusGroup {
  ACTIVITY,
  MOOD,
  CONTACT
}
