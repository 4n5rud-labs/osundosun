package com.osondoson.server.domain.notification.dto;

import com.osondoson.server.domain.notification.entity.NotificationKind;
import java.time.Instant;
import java.util.UUID;

/** "오늘", "어제"로 묶기와 "5분 전" 같은 때 표시는 앱이 createdAt으로 한다. */
public record NotificationResponse(
    UUID id,
    UUID familyId,
    NotificationKind kind,
    String title,
    String detail,
    UUID actorId,
    String targetId,
    Instant createdAt,
    boolean unread
) {
}
