package com.osondoson.server.domain.steps.dto;

public record StepSettingsResponse(
    int goal,
    boolean shareMine,
    boolean notifyGoal,
    boolean eveningSummary
) {
}
