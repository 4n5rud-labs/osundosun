package com.osondoson.server.domain.calendar.dto;

import com.osondoson.server.domain.calendar.entity.CalendarEvent;
import com.osondoson.server.domain.calendar.entity.Reminder;
import com.osondoson.server.domain.calendar.entity.RepeatRule;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.UUID;

/**
 * 일정 추가와 고치기. start, end는 2026-11-04T15:00:00+09:00처럼 시간대를 붙여 보낸다.
 * 하루 종일 일정이면 날짜만 보고 시간은 버린다(end는 마지막 날).
 */
public record EventRequest(
    @NotBlank(message = "일정 이름을 입력해 주세요.")
    @Size(max = CalendarEvent.TITLE_MAX_LENGTH, message = "일정 이름은 40자 이하로 입력해 주세요.")
    String title,
    @NotNull(message = "시작하는 때를 골라 주세요.")
    OffsetDateTime start,
    OffsetDateTime end,
    boolean allDay,
    @Size(max = CalendarEvent.LOCATION_MAX_LENGTH, message = "장소는 60자 이하로 입력해 주세요.")
    String location,
    @NotNull(message = "반복을 골라 주세요.")
    RepeatRule repeat,
    @NotNull(message = "알림 목록을 보내 주세요.")
    @Size(max = 4, message = "알림은 4개까지 고를 수 있습니다.")
    List<@NotNull Reminder> reminders,
    @NotNull(message = "함께할 사람 목록을 보내 주세요.")
    @Size(max = 50, message = "함께할 사람이 너무 많습니다.")
    List<@NotNull UUID> attendeeIds
) {
}
