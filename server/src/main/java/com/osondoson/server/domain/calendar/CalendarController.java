package com.osondoson.server.domain.calendar;

import com.osondoson.server.domain.calendar.dto.AttendanceRequest;
import com.osondoson.server.domain.calendar.dto.EventCommentRequest;
import com.osondoson.server.domain.calendar.dto.EventListResponse;
import com.osondoson.server.domain.calendar.dto.EventRequest;
import com.osondoson.server.domain.calendar.dto.EventResponse;
import com.osondoson.server.domain.calendar.dto.ShareSettingsRequest;
import com.osondoson.server.domain.calendar.dto.ShareSettingsResponse;
import com.osondoson.server.domain.calendar.dto.SyncSharedEventsRequest;
import com.osondoson.server.global.security.CurrentUserId;
import jakarta.validation.Valid;
import java.time.LocalDate;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 캘린더 API. 가족 일정은 /families/{familyId}/events, 내 일정 공유 설정과 업로드는 /me/calendar-share 아래에 둔다. */
@RestController
@RequiredArgsConstructor
public class CalendarController {

  private static final String EVENTS = "/api/v1/families/{familyId}/events";

  private final CalendarService calendarService;
  private final CalendarShareService calendarShareService;

  /** GET .../events?from=&to=. 기간(가족 시간대 날짜, 양끝 포함)의 가족 일정 회차와 가족이 나눈 개인 일정. */
  @GetMapping(EVENTS)
  public EventListResponse getEvents(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @RequestParam LocalDate from,
      @RequestParam LocalDate to) {
    return calendarService.getEvents(familyId, userId, from, to);
  }

  /** GET .../events/{id}. 일정 상세. 반복 일정이면 첫 회차 기준이다. */
  @GetMapping(EVENTS + "/{eventId}")
  public EventResponse getEvent(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID eventId) {
    return calendarService.getEvent(familyId, userId, eventId);
  }

  /** POST .../events. 일정을 만들고 다른 가족에게 알린다. 201. */
  @PostMapping(EVENTS)
  @ResponseStatus(HttpStatus.CREATED)
  public EventResponse create(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @Valid @RequestBody EventRequest request) {
    return calendarService.create(familyId, userId, request);
  }

  /** PUT .../events/{id}. 가족 누구나 고친다. */
  @PutMapping(EVENTS + "/{eventId}")
  public EventResponse update(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @PathVariable UUID eventId,
      @Valid @RequestBody EventRequest request) {
    return calendarService.update(familyId, userId, eventId, request);
  }

  /** DELETE .../events/{id}. 가족 누구나 지운다. 204. */
  @DeleteMapping(EVENTS + "/{eventId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID eventId) {
    calendarService.delete(familyId, userId, eventId);
  }

  /** POST .../events/{id}/comments. 일정에 댓글을 쓴다. 201. */
  @PostMapping(EVENTS + "/{eventId}/comments")
  @ResponseStatus(HttpStatus.CREATED)
  public EventResponse addComment(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @PathVariable UUID eventId,
      @Valid @RequestBody EventCommentRequest request) {
    return calendarService.addComment(familyId, userId, eventId, request.body());
  }

  /** PUT .../events/{id}/attendance. 갈게요, 늦어요, 못 가요 중 내 답을 정한다. */
  @PutMapping(EVENTS + "/{eventId}/attendance")
  public EventResponse setMyAttendance(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @PathVariable UUID eventId,
      @Valid @RequestBody AttendanceRequest request) {
    return calendarService.setMyAttendance(familyId, userId, eventId, request.state());
  }

  /** GET /api/v1/me/calendar-share. 내 공개 범위와 폰 캘린더 목록. */
  @GetMapping("/api/v1/me/calendar-share")
  public ShareSettingsResponse getShareSettings(@CurrentUserId UUID userId) {
    return calendarShareService.getSettings(userId);
  }

  /** PUT /api/v1/me/calendar-share. 공개 범위와 나눌 캘린더를 바꾼다. */
  @PutMapping("/api/v1/me/calendar-share")
  public ShareSettingsResponse updateShareSettings(
      @CurrentUserId UUID userId, @Valid @RequestBody ShareSettingsRequest request) {
    return calendarShareService.updateSettings(userId, request);
  }

  /** deviceCalendarId에 /가 들어갈 수 있어서 경로 대신 쿼리로 받는다. */
  @PutMapping("/api/v1/me/calendar-share/events")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void syncSharedEvents(
      @CurrentUserId UUID userId,
      @RequestParam String deviceCalendarId,
      @Valid @RequestBody SyncSharedEventsRequest request) {
    calendarShareService.syncEvents(userId, deviceCalendarId, request);
  }
}
