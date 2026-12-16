package com.osondoson.server.domain.steps.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;
import java.util.List;

/** 앱이 Health Connect에서 읽은 날짜별 걸음 수. 같은 날은 덮어쓴다. */
public record UploadStepsRequest(
    @NotNull(message = "걸음 수를 보내 주세요.")
    @Size(min = 1, max = 8, message = "한 번에 8일까지 보낼 수 있습니다.")
    List<@Valid Day> days
) {

  public record Day(
      @NotNull(message = "날짜를 보내 주세요.")
      LocalDate day,
      @PositiveOrZero(message = "걸음 수는 0 이상이어야 합니다.")
      @Max(value = 200_000, message = "걸음 수가 너무 큽니다.")
      int steps
  ) {
  }
}
