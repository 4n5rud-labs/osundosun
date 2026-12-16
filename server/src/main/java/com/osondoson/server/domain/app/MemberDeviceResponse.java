package com.osondoson.server.domain.app;

import java.time.Instant;
import java.util.UUID;

/**
 * 구성원마다 가장 최근에 앱을 켠 기기 하나만 보여 준다. 한 번도 보고하지 않았으면 목록에 없다.
 */
public record MemberDeviceResponse(
    UUID userId,
    Instant lastSeenAt,
    String appVersion,
    boolean notificationsAllowed,
    boolean stepsAllowed,
    boolean updateNeeded
) {
}
