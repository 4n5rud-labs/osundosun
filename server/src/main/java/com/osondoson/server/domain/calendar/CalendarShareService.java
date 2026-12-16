package com.osondoson.server.domain.calendar;

import com.osondoson.server.domain.calendar.dto.ShareSettingsRequest;
import com.osondoson.server.domain.calendar.dto.ShareSettingsResponse;
import com.osondoson.server.domain.calendar.dto.SyncSharedEventsRequest;
import com.osondoson.server.domain.calendar.entity.CalendarShareSetting;
import com.osondoson.server.domain.calendar.entity.LinkedCalendar;
import com.osondoson.server.domain.calendar.entity.SharedEvent;
import com.osondoson.server.domain.calendar.entity.ShareVisibility;
import com.osondoson.server.domain.calendar.repository.CalendarShareSettingRepository;
import com.osondoson.server.domain.calendar.repository.LinkedCalendarRepository;
import com.osondoson.server.domain.calendar.repository.SharedEventRepository;
import com.osondoson.server.global.error.CustomException;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 내 일정 공유. 폰 캘린더 목록, 나눌지, 앱이 올리는 개인 일정. */
@Service
@RequiredArgsConstructor
public class CalendarShareService {

  private static final Duration MAX_SYNC_WINDOW = Duration.ofDays(100);

  private final CalendarShareSettingRepository calendarShareSettingRepository;
  private final LinkedCalendarRepository linkedCalendarRepository;
  private final SharedEventRepository sharedEventRepository;
  private final Clock clock;

  /** CalendarController.getShareSettings가 부른다. 설정 줄이 없으면 기본(제목까지 보이기). */
  @Transactional(readOnly = true)
  public ShareSettingsResponse getSettings(UUID userId) {
    return toResponse(userId);
  }

  /**
   * CalendarController.updateShareSettings가 부른다. 앱은 폰의 캘린더 목록 전체를 보낸다.
   * 목록에서 빠진 캘린더(폰에서 지운 캘린더)는 연결 줄과 올라온 일정을 함께 지운다.
   */
  @Transactional
  public ShareSettingsResponse updateSettings(UUID userId, ShareSettingsRequest request) {
    CalendarShareSetting setting = calendarShareSettingRepository.findById(userId)
        .orElseGet(() -> CalendarShareSetting.of(userId));
    setting.change(request.visibility(), Instant.now(clock));
    calendarShareSettingRepository.save(setting);

    Set<String> keep = request.calendars().stream()
        .map(ShareSettingsRequest.Calendar::deviceCalendarId)
        .collect(Collectors.toSet());
    for (LinkedCalendar existing : linkedCalendarRepository.findAllByUserIdOrderByNameAsc(userId)) {
      if (!keep.contains(existing.getDeviceCalendarId())) {
        sharedEventRepository.deleteAllByLinkedCalendarId(existing.getId());
        linkedCalendarRepository.deleteById(existing.getId());
      }
    }
    for (ShareSettingsRequest.Calendar item : request.calendars()) {
      LinkedCalendar calendar = linkedCalendarRepository
          .findByUserIdAndDeviceCalendarId(userId, item.deviceCalendarId())
          .orElseGet(() -> LinkedCalendar.of(userId, item.deviceCalendarId()));
      calendar.update(item.name().strip(), item.source().strip(), item.shared());
      linkedCalendarRepository.save(calendar);
      if (!item.shared()) {
        // 나누기를 끄면 이미 올라온 일정도 바로 지운다.
        sharedEventRepository.deleteAllByLinkedCalendarId(calendar.getId());
      }
    }
    return toResponse(userId);
  }

  /**
   * CalendarController.syncSharedEvents가 부른다. 앱이 폰 캘린더에서 읽은 기간 [from, to)의 일정을 통째로 바꾼다.
   * 기간 안의 옛 일정을 지우고 다시 넣는 이유: 폰에서 지운 일정을 서버가 알 방법이 이것뿐이다. 기간은 100일까지 받는다.
   * 같은 externalId가 두 번 오면 첫 것만 쓴다(폰 캘린더 API가 반복 일정을 중복으로 줄 때가 있다).
   */
  @Transactional
  public void syncEvents(UUID userId, String deviceCalendarId, SyncSharedEventsRequest request) {
    if (!request.to().isAfter(request.from())
        || Duration.between(request.from(), request.to()).compareTo(MAX_SYNC_WINDOW) > 0) {
      throw new CustomException(CalendarErrorCode.EVENT_QUERY_RANGE_INVALID);
    }
    LinkedCalendar calendar = linkedCalendarRepository.findByUserIdAndDeviceCalendarId(userId, deviceCalendarId)
        .filter(LinkedCalendar::isShared)
        .orElseThrow(() -> new CustomException(CalendarErrorCode.LINKED_CALENDAR_NOT_SHARED));
    sharedEventRepository.deleteInWindow(calendar.getId(), request.from(), request.to());
    List<SharedEvent> events = request.events().stream()
        .filter(event -> !event.start().isBefore(request.from()) && event.start().isBefore(request.to()))
        .collect(Collectors.toMap(
            SyncSharedEventsRequest.Event::externalId, event -> event, (first, second) -> first))
        .values()
        .stream()
        .map(event -> SharedEvent.of(
            calendar.getId(),
            userId,
            event.externalId(),
            event.title().strip(),
            event.start(),
            event.end(),
            event.allDay()))
        .toList();
    sharedEventRepository.saveAll(events);
  }

  private ShareSettingsResponse toResponse(UUID userId) {
    ShareVisibility visibility = calendarShareSettingRepository.findById(userId)
        .map(CalendarShareSetting::getVisibility)
        .orElse(ShareVisibility.TITLES);
    List<ShareSettingsResponse.Calendar> calendars = linkedCalendarRepository.findAllByUserIdOrderByNameAsc(userId)
        .stream()
        .map(calendar -> new ShareSettingsResponse.Calendar(
            calendar.getDeviceCalendarId(), calendar.getName(), calendar.getSource(), calendar.isShared()))
        .toList();
    return new ShareSettingsResponse(visibility, calendars);
  }
}
