package com.osondoson.server.domain.calendar.dto;

import java.util.List;

/** 시작 순서. */
public record EventListResponse(List<EventResponse> events) {
}
