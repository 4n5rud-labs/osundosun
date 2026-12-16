package com.osondoson.server.domain.status.dto;

import com.osondoson.server.domain.status.entity.StatusDuration;
import com.osondoson.server.domain.status.entity.StatusOption;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** 상태를 정한 적이 없거나 유지 시간이 지났으면 options는 비고 나머지는 null이다. */
public record MemberStatusResponse(
    UUID memberId,
    List<StatusOption> options,
    String note,
    StatusDuration duration,
    Instant updatedAt,
    Instant expiresAt,
    boolean me
) {
}
