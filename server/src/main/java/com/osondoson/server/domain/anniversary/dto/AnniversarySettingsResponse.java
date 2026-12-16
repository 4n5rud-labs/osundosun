package com.osondoson.server.domain.anniversary.dto;

/** 음력은 늘 서버가 해마다 바꿔 주므로 autoLunar는 항상 true다. 앱 화면 호환용으로 남겼다. */
public record AnniversarySettingsResponse(boolean remindWeekBefore, boolean autoLunar) {
}
