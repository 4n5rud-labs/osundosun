package com.osondoson.server.domain.notification.dto;

import java.util.List;

/** nextCursor가 null이면 마지막 쪽이다. */
public record NotificationPageResponse(List<NotificationResponse> notifications, String nextCursor) {
}
