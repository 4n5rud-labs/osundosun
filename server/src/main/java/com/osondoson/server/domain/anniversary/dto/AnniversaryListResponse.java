package com.osondoson.server.domain.anniversary.dto;

import java.util.List;

/** 가까운 날부터. */
public record AnniversaryListResponse(List<AnniversaryResponse> anniversaries) {
}
