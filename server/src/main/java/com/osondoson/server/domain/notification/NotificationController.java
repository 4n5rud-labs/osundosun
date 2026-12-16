package com.osondoson.server.domain.notification;

import com.osondoson.server.domain.notification.dto.DeviceTokenRequest;
import com.osondoson.server.domain.notification.dto.NotificationPageResponse;
import com.osondoson.server.domain.notification.dto.NotificationSettingsRequest;
import com.osondoson.server.domain.notification.dto.NotificationSettingsResponse;
import com.osondoson.server.domain.notification.dto.UnreadResponse;
import com.osondoson.server.global.security.CurrentUserId;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 내 알림함, 알림 설정, 푸시 토큰 API. 모두 /api/v1/me 아래(내 것만 다룬다). */
@RestController
@RequestMapping("/api/v1/me")
@RequiredArgsConstructor
public class NotificationController {

  private final NotificationService notificationService;

  /** GET /me/notifications?familyId=&cursor=&size=. 최신순 한 쪽. 다음 쪽은 nextCursor를 그대로 보낸다. */
  @GetMapping("/notifications")
  public NotificationPageResponse getInbox(
      @CurrentUserId UUID userId,
      @RequestParam(required = false) UUID familyId,
      @RequestParam(required = false) String cursor,
      @RequestParam(required = false) Integer size) {
    return notificationService.getInbox(userId, familyId, cursor, size);
  }

  /** GET /me/notifications/unread. 홈 종 아이콘의 빨간 점. */
  @GetMapping("/notifications/unread")
  public UnreadResponse getUnread(@CurrentUserId UUID userId) {
    return notificationService.getUnread(userId);
  }

  /** POST /me/notifications/read-all. 알림함을 열면 앱이 부른다. */
  @PostMapping("/notifications/read-all")
  public UnreadResponse markAllRead(@CurrentUserId UUID userId) {
    return notificationService.markAllRead(userId);
  }

  /** GET /me/notification-settings. */
  @GetMapping("/notification-settings")
  public NotificationSettingsResponse getSettings(@CurrentUserId UUID userId) {
    return notificationService.getSettings(userId);
  }

  /** PUT /me/notification-settings. 설정 전체를 받아 덮어쓴다. */
  @PutMapping("/notification-settings")
  public NotificationSettingsResponse updateSettings(
      @CurrentUserId UUID userId, @Valid @RequestBody NotificationSettingsRequest request) {
    return notificationService.updateSettings(userId, request);
  }

  /** PUT /me/devices. FCM 토큰을 등록하거나 바꾼다. 같은 기기면 덮어쓰므로 PUT이다. 204. */
  @PutMapping("/devices")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void registerDevice(@CurrentUserId UUID userId, @Valid @RequestBody DeviceTokenRequest request) {
    notificationService.registerDevice(userId, request);
  }

  /** DELETE /me/devices/{deviceId}. 로그아웃 전에 부른다(로그아웃한 폰에 가족 알림이 가지 않게). 204. */
  @DeleteMapping("/devices/{deviceId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void unregisterDevice(@CurrentUserId UUID userId, @PathVariable String deviceId) {
    notificationService.unregisterDevice(userId, deviceId);
  }
}
