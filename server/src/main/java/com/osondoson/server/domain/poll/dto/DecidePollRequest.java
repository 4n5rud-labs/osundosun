package com.osondoson.server.domain.poll.dto;

import jakarta.validation.constraints.NotNull;
import java.util.UUID;

public record DecidePollRequest(@NotNull UUID optionId) {
}
