package com.osondoson.server.domain.anniversary.dto;

import com.osondoson.server.domain.anniversary.entity.AnniversaryKind;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * nextDate는 오늘(가족 시간대)이나 그 뒤로 가장 가까운 양력 날짜다. 음력이면 서버가 바꿔 준 날이다.
 * wishOwnerId는 한 사람의 생일일 때 그 사람이고, 앱은 여기서 위시리스트로 잇는다.
 */
public record AnniversaryResponse(
    UUID id,
    String title,
    AnniversaryKind kind,
    List<UUID> memberIds,
    int month,
    int day,
    boolean lunar,
    Integer startYear,
    LocalDate nextDate,
    UUID wishOwnerId
) {
}
