package com.osondoson.server.domain.steps.dto;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;

/** goal은 가족 목표라 바꾸면 모두에게 바뀐다. 나머지는 나에게만 적용된다. */
public record StepSettingsRequest(
    @Min(value = 1_000, message = "목표는 1,000걸음 이상으로 정해 주세요.")
    @Max(value = 1_000_000, message = "목표가 너무 큽니다.")
    int goal,
    boolean shareMine,
    boolean notifyGoal,
    boolean eveningSummary
) {
}
