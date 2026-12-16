package com.osondoson.server.domain.calendar.dto;

import com.osondoson.server.domain.calendar.entity.ShareVisibility;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;

/**
 * 폰에 있는 캘린더 목록 전체와 각각 나눌지. 목록에서 빠진 캘린더는 그 일정과 함께 지운다.
 * 나누기를 끈 캘린더의 일정도 바로 지운다.
 */
public record ShareSettingsRequest(
    @NotNull(message = "보여 줄 범위를 골라 주세요.")
    ShareVisibility visibility,
    @NotNull(message = "캘린더 목록을 보내 주세요.")
    @Size(max = 30, message = "캘린더가 너무 많습니다.")
    List<@Valid Calendar> calendars
) {

  public record Calendar(
      @NotBlank(message = "캘린더 id를 보내 주세요.")
      @Size(max = 200, message = "캘린더 id가 너무 깁니다.")
      String deviceCalendarId,
      @NotBlank(message = "캘린더 이름을 보내 주세요.")
      @Size(max = 60, message = "캘린더 이름이 너무 깁니다.")
      String name,
      @NotBlank(message = "캘린더 출처를 보내 주세요.")
      @Size(max = 30, message = "캘린더 출처가 너무 깁니다.")
      String source,
      boolean shared
  ) {
  }
}
