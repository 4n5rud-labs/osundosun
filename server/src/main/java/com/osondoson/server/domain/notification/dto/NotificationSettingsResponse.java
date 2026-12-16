package com.osondoson.server.domain.notification.dto;

import com.osondoson.server.domain.notification.entity.NotificationSetting;

/** 알림 설정 화면의 값. 요청(NotificationSettingsRequest)과 모양이 같다. */
public record NotificationSettingsResponse(
    boolean dailyPick,
    boolean familyStatus,
    boolean reactions,
    boolean events,
    boolean album,
    boolean quietHours,
    int quietStartHour,
    int quietEndHour
) {

  /** 엔티티에서 응답으로. */
  public static NotificationSettingsResponse of(NotificationSetting setting) {
    return new NotificationSettingsResponse(
        setting.isDailyPick(),
        setting.isFamilyStatus(),
        setting.isReactions(),
        setting.isEvents(),
        setting.isAlbum(),
        setting.isQuietEnabled(),
        setting.getQuietStart(),
        setting.getQuietEnd());
  }
}
