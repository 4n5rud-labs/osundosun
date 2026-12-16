package com.osondoson.server.domain.calendar.dto;

import com.osondoson.server.domain.calendar.entity.AttendState;
import jakarta.validation.constraints.NotNull;

public record AttendanceRequest(
    @NotNull(message = "참석 여부를 골라 주세요.")
    AttendState state
) {
}
