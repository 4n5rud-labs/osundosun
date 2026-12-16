package com.osondoson.server.domain.memo.dto;

import com.osondoson.server.domain.memo.entity.MemoCategory;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * 잠긴 메모도 본문을 내려준다. 자물쇠는 앱이 지문이나 화면 잠금을 묻는 표시이고,
 * 서버가 막는 범위는 볼 사람(audienceIds)이다.
 */
public record MemoResponse(
    UUID id,
    MemoCategory category,
    String title,
    String content,
    boolean locked,
    List<UUID> audienceIds,
    UUID updatedById,
    Instant updatedAt
) {
}
