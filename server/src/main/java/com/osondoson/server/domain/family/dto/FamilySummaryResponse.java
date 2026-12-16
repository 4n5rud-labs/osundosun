package com.osondoson.server.domain.family.dto;

import java.util.UUID;

public record FamilySummaryResponse(UUID id, String name, long memberCount) {
}
