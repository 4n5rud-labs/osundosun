package com.osondoson.server.domain.notification.dto;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;

/** 통째로 보낸다. 조용한 시간은 가족 시간대의 시(0부터 23)다. */
public record NotificationSettingsRequest(
    @NotNull Boolean dailyPick,
    @NotNull Boolean familyStatus,
    @NotNull Boolean reactions,
    @NotNull Boolean events,
    @NotNull Boolean album,
    @NotNull Boolean quietHours,
    @NotNull @Min(0) @Max(23) Integer quietStartHour,
    @NotNull @Min(0) @Max(23) Integer quietEndHour
) {
}
