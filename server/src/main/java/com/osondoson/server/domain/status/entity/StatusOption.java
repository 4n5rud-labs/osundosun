package com.osondoson.server.domain.status.entity;

/** 앱의 StatusOption과 같은 목록이다. 앱은 이름을 대문자 스네이크로 바꿔 보낸다. */
public enum StatusOption {
  WORKING(StatusGroup.ACTIVITY, "일하는 중"),
  MOVING(StatusGroup.ACTIVITY, "이동 중"),
  EXERCISING(StatusGroup.ACTIVITY, "운동 중"),
  EATING(StatusGroup.ACTIVITY, "밥 먹는 중"),
  STUDYING(StatusGroup.ACTIVITY, "공부 중"),
  RESTING(StatusGroup.ACTIVITY, "쉬는 중"),
  SLEEPING(StatusGroup.ACTIVITY, "자는 중"),
  HOSPITAL(StatusGroup.ACTIVITY, "병원 가는 중"),
  TRAVELING(StatusGroup.ACTIVITY, "여행 중"),
  FINE(StatusGroup.MOOD, "잘 지내요"),
  HAPPY(StatusGroup.MOOD, "기분 좋아요"),
  SOSO(StatusGroup.MOOD, "그저 그래요"),
  TIRED(StatusGroup.MOOD, "피곤해요"),
  SICK(StatusGroup.MOOD, "아파요"),
  CALL_OK(StatusGroup.CONTACT, "통화 괜찮아요"),
  BUSY(StatusGroup.CONTACT, "지금은 바빠요"),
  SLOW_REPLY(StatusGroup.CONTACT, "답장 늦어요");

  private final StatusGroup group;
  private final String label;

  StatusOption(StatusGroup group, String label) {
    this.group = group;
    this.label = label;
  }

  /** 알림 글에 쓰는 이름. 앱의 label과 같다. */
  public String label() {
    return label;
  }

  /** 묶음(하는 일, 기분, 연락). 묶음마다 하나만 고를 수 있다. */
  public StatusGroup group() {
    return group;
  }
}
