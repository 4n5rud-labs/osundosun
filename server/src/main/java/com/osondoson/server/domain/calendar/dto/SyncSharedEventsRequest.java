package com.osondoson.server.domain.calendar.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;

/**
 * 나누기로 한 캘린더 하나의 [from, to) 기간 일정. 서버는 그 기간의 예전 일정을 지우고 이 목록으로 바꾼다.
 * 반복 일정은 앱이 펼쳐서 날마다 한 줄씩 보낸다.
 */
public record SyncSharedEventsRequest(
    @NotNull(message = "기간 시작을 보내 주세요.")
    Instant from,
    @NotNull(message = "기간 끝을 보내 주세요.")
    Instant to,
    @NotNull(message = "일정 목록을 보내 주세요.")
    @Size(max = 500, message = "한 번에 500개까지 보낼 수 있습니다.")
    List<@Valid Event> events
) {

  public record Event(
      @NotBlank(message = "일정 id를 보내 주세요.")
      @Size(max = 200, message = "일정 id가 너무 깁니다.")
      String externalId,
      @NotBlank(message = "일정 이름을 보내 주세요.")
      @Size(max = 100, message = "일정 이름이 너무 깁니다.")
      String title,
      @NotNull(message = "시작하는 때를 보내 주세요.")
      Instant start,
      Instant end,
      boolean allDay
  ) {
  }
}
