package com.osondoson.server.domain.notification.dto;

/** 안 읽은 알림이 있는지와 그 수. */
public record UnreadResponse(boolean hasUnread, long count) {
}
