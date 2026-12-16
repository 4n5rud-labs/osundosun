package com.osondoson.server.domain.app;

import com.osondoson.server.domain.notification.entity.DevicePlatform;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/**
 * 앱이 켜질 때마다 보낸다. 가족 설정의 "가족 폰 상태"가 이 값을 보여 준다.
 */
public record DeviceReportRequest(
    @NotBlank @Size(max = 100) String deviceId,
    @NotNull DevicePlatform platform,
    @NotBlank @Size(max = 20) @Pattern(regexp = "\\d+(\\.\\d+){0,2}([+-].*)?") String appVersion,
    boolean notificationsAllowed,
    boolean stepsAllowed
) {
}
