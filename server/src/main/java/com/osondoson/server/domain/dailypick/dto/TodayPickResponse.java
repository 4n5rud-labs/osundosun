package com.osondoson.server.domain.dailypick.dto;

import java.time.LocalDate;
import java.util.UUID;

/**
 * 오늘의 질문. 내가 고르기 전에는 winnerId, winnerVotes, reasonCount가 비어 있다(결과는 고른 사람에게만 열린다).
 */
public record TodayPickResponse(
    LocalDate date,
    String question,
    int pickedCount,
    int totalCount,
    UUID myPickId,
    UUID winnerId,
    Integer winnerVotes,
    Integer reasonCount
) {
}
