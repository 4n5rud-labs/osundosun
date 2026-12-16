package com.osondoson.server.domain.notification;

import com.osondoson.server.domain.notification.dto.DeviceTokenRequest;
import com.osondoson.server.domain.notification.dto.NotificationPageResponse;
import com.osondoson.server.domain.notification.dto.NotificationResponse;
import com.osondoson.server.domain.notification.dto.NotificationSettingsRequest;
import com.osondoson.server.domain.notification.dto.NotificationSettingsResponse;
import com.osondoson.server.domain.notification.dto.UnreadResponse;
import com.osondoson.server.domain.notification.entity.Notification;
import com.osondoson.server.domain.notification.entity.NotificationSetting;
import com.osondoson.server.domain.notification.repository.DeviceTokenRepository;
import com.osondoson.server.domain.notification.repository.NotificationRepository;
import com.osondoson.server.domain.notification.repository.NotificationSettingRepository;
import com.osondoson.server.global.error.CustomException;
import java.time.Clock;
import java.time.Instant;
import java.time.format.DateTimeParseException;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 받은 알림함, 알림 설정, 푸시 토큰. 모두 내 것만 다룬다. */
@Service
@RequiredArgsConstructor
public class NotificationService {

  private static final int DEFAULT_PAGE_SIZE = 30;
  private static final int MAX_PAGE_SIZE = 100;
  private static final Instant MAX_TIME = Instant.parse("9999-01-01T00:00:00Z");
  private static final UUID MAX_UUID = new UUID(-1L, -1L);
  private static final String CURSOR_SEPARATOR = "_";

  private final NotificationRepository notificationRepository;
  private final NotificationSettingRepository notificationSettingRepository;
  private final DeviceTokenRepository deviceTokenRepository;
  private final Clock clock;

  /**
   * NotificationController.getInbox가 부른다. familyId를 주면 그 가족 알림만. 알림은 90일 동안 남는다.
   * 커서는 앨범과 같은 키셋 방식("만든때_id")이다. 오프셋을 쓰면 읽는 사이 새 알림이 들어올 때 같은 줄이 다음 쪽에 또 나온다. 깨진 커서는 NOTIFICATION_CURSOR_INVALID(400)로 앱이 처음부터 다시 부르게 한다.
   */
  @Transactional(readOnly = true)
  public NotificationPageResponse getInbox(UUID userId, UUID familyId, String cursor, Integer size) {
    int limit = DEFAULT_PAGE_SIZE;
    if (size != null && size > 0) {
      limit = Math.min(size, MAX_PAGE_SIZE);
    }
    Instant cursorAt = MAX_TIME;
    UUID cursorId = MAX_UUID;
    if (cursor != null && !cursor.isBlank()) {
      String[] parts = cursor.split(CURSOR_SEPARATOR, 2);
      try {
        cursorAt = Instant.parse(parts[0]);
        cursorId = UUID.fromString(parts[1]);
      } catch (DateTimeParseException | IllegalArgumentException | ArrayIndexOutOfBoundsException exception) {
        throw new CustomException(NotificationErrorCode.NOTIFICATION_CURSOR_INVALID);
      }
    }
    List<Notification> page;
    if (familyId == null) {
      page = notificationRepository.findPage(userId, cursorAt, cursorId, limit + 1);
    } else {
      page = notificationRepository.findPageInFamily(userId, familyId, cursorAt, cursorId, limit + 1);
    }
    String nextCursor = null;
    if (page.size() > limit) {
      page = page.subList(0, limit);
      Notification last = page.getLast();
      nextCursor = last.getCreatedAt() + CURSOR_SEPARATOR + last.getId();
    }
    List<NotificationResponse> items = page.stream()
        .map(notification -> new NotificationResponse(
            notification.getId(),
            notification.getFamilyId(),
            notification.getKind(),
            notification.getTitle(),
            notification.getDetail(),
            notification.getActorId(),
            notification.getTargetId(),
            notification.getCreatedAt(),
            notification.isUnread()))
        .toList();
    return new NotificationPageResponse(items, nextCursor);
  }

  /** NotificationController.getUnread가 부른다. 안 읽은 알림 수. */
  @Transactional(readOnly = true)
  public UnreadResponse getUnread(UUID userId) {
    long count = notificationRepository.countByRecipientIdAndReadAtIsNull(userId);
    return new UnreadResponse(count > 0, count);
  }

  /** NotificationController.markAllRead가 부른다. 한 줄씩이 아니라 전부 읽음으로 하는 이유: 알림함 화면이 열리면 다 본 것으로 치는 기획이다. 바뀐 뒤의 값(0)을 돌려줘 앱이 다시 부르지 않게 한다. */
  @Transactional
  public UnreadResponse markAllRead(UUID userId) {
    notificationRepository.markAllRead(userId, Instant.now(clock));
    return new UnreadResponse(false, 0);
  }

  /** NotificationController.getSettings가 부른다. 저장한 적 없으면 기본값. */
  @Transactional(readOnly = true)
  public NotificationSettingsResponse getSettings(UUID userId) {
    return NotificationSettingsResponse.of(settingOf(userId));
  }

  /** NotificationController.updateSettings가 부른다. 줄이 없으면 기본값 엔티티를 만들어 저장한다(Persistable로 새 줄인지 알린다). */
  @Transactional
  public NotificationSettingsResponse updateSettings(UUID userId, NotificationSettingsRequest request) {
    NotificationSetting setting = settingOf(userId);
    setting.change(
        request.dailyPick(),
        request.familyStatus(),
        request.reactions(),
        request.events(),
        request.album(),
        request.quietHours(),
        request.quietStartHour(),
        request.quietEndHour(),
        Instant.now(clock));
    return NotificationSettingsResponse.of(notificationSettingRepository.save(setting));
  }

  /**
   * NotificationController.registerDevice가 부른다.
   * 같은 폰에서 다른 계정으로 로그인하면 FCM 토큰이 같다. 옛 계정 줄을 먼저 지워야 엄마 폰에 아빠 알림이 가는 일이 없다. 그다음 (사람, 기기)로 upsert한다.
   */
  @Transactional
  public void registerDevice(UUID userId, DeviceTokenRequest request) {
    String token = request.token().strip();
    String deviceId = request.deviceId().strip();
    deviceTokenRepository.deleteOtherOwners(token, userId, deviceId);
    deviceTokenRepository.upsert(userId, deviceId, token, request.platform().name(), Instant.now(clock));
  }

  /** NotificationController.unregisterDevice가 부른다. 없는 기기여도 204다(로그아웃이 실패하지 않게). */
  @Transactional
  public void unregisterDevice(UUID userId, String deviceId) {
    deviceTokenRepository.deleteByUserIdAndDeviceId(userId, deviceId);
  }

  /** 내 설정. 줄이 없으면 기본값(가입할 때 줄을 미리 만들지 않는다). */
  private NotificationSetting settingOf(UUID userId) {
    return notificationSettingRepository.findById(userId).orElseGet(() -> NotificationSetting.defaults(userId));
  }
}
