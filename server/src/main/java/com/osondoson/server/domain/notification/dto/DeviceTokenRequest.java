package com.osondoson.server.domain.notification.dto;

import com.osondoson.server.domain.notification.entity.DevicePlatform;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** deviceId는 로그인할 때 보낸 것과 같은 값이다. 앱은 켤 때마다, 그리고 FCM이 토큰을 바꿀 때 보낸다. */
public record DeviceTokenRequest(
    @NotBlank @Size(max = 100) String deviceId,
    @NotBlank @Size(max = 512) String token,
    @NotNull DevicePlatform platform
) {
}
