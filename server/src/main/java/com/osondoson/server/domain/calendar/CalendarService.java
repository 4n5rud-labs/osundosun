package com.osondoson.server.domain.calendar;

import com.osondoson.server.domain.calendar.dto.EventListResponse;
import com.osondoson.server.domain.calendar.dto.EventRequest;
import com.osondoson.server.domain.calendar.dto.EventResponse;
import com.osondoson.server.domain.calendar.entity.AttendState;
import com.osondoson.server.domain.calendar.entity.CalendarEvent;
import com.osondoson.server.domain.calendar.entity.CalendarShareSetting;
import com.osondoson.server.domain.calendar.entity.EventAttendee;
import com.osondoson.server.domain.calendar.entity.EventComment;
import com.osondoson.server.domain.calendar.entity.EventReminder;
import com.osondoson.server.domain.calendar.entity.LinkedCalendar;
import com.osondoson.server.domain.calendar.entity.Reminder;
import com.osondoson.server.domain.calendar.entity.RepeatRule;
import com.osondoson.server.domain.calendar.entity.SharedEvent;
import com.osondoson.server.domain.calendar.entity.ShareVisibility;
import com.osondoson.server.domain.calendar.repository.CalendarEventRepository;
import com.osondoson.server.domain.calendar.repository.CalendarShareSettingRepository;
import com.osondoson.server.domain.calendar.repository.EventAttendeeRepository;
import com.osondoson.server.domain.calendar.repository.EventCommentRepository;
import com.osondoson.server.domain.calendar.repository.EventReminderRepository;
import com.osondoson.server.domain.calendar.repository.LinkedCalendarRepository;
import com.osondoson.server.domain.calendar.repository.SharedEventRepository;
import com.osondoson.server.domain.family.FamilyAccess;
import com.osondoson.server.domain.family.FamilyService;
import com.osondoson.server.domain.notification.Notifier;
import com.osondoson.server.domain.notification.entity.NotificationKind;
import com.osondoson.server.global.error.CustomException;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 가족 일정. 일정은 가족 누구나 만들고 고친다. 반복 일정은 한 줄로 저장하고 조회할 때 EventOccurrences로 펼친다.
 * 가족이 나눈 개인 일정(SharedEvent)은 CalendarShareService가 저장하고, 조회 때 여기서 가족 일정과 섞는다.
 */
@Service
@RequiredArgsConstructor
public class CalendarService {

  private static final long MAX_QUERY_DAYS = 62;

  private final CalendarEventRepository calendarEventRepository;
  private final EventAttendeeRepository eventAttendeeRepository;
  private final EventReminderRepository eventReminderRepository;
  private final EventCommentRepository eventCommentRepository;
  private final LinkedCalendarRepository linkedCalendarRepository;
  private final SharedEventRepository sharedEventRepository;
  private final CalendarShareSettingRepository calendarShareSettingRepository;
  private final FamilyAccess familyAccess;
  private final Notifier notifier;
  private final FamilyService familyService;
  private final Clock clock;

  /**
   * CalendarController.getEvents가 부른다. 기간은 62일까지(두 달 화면)만 받아 반복 일정 펼치기가 커지지 않게 한다.
   * 날짜로 받는 이유: 앱의 한 달 화면은 "가족 시간대로 1일부터 말일"이 필요하고, 그 경계 계산을 서버가 한 곳에서 한다.
   */
  @Transactional(readOnly = true)
  public EventListResponse getEvents(UUID familyId, UUID userId, LocalDate from, LocalDate to) {
    familyAccess.requireActiveMember(familyId, userId);
    if (to.isBefore(from) || ChronoUnit.DAYS.between(from, to) >= MAX_QUERY_DAYS) {
      throw new CustomException(CalendarErrorCode.EVENT_QUERY_RANGE_INVALID);
    }
    ZoneId zone = zoneOf(familyId);
    Instant fromInstant = from.atStartOfDay(zone).toInstant();
    Instant toInstant = to.plusDays(1).atStartOfDay(zone).toInstant();

    List<CalendarEvent> candidates =
        calendarEventRepository.findCandidates(familyId, fromInstant, toInstant, RepeatRule.NONE);
    Map<UUID, Details> details = detailsOf(candidates);
    Stream<EventResponse> familyEvents = candidates.stream()
        .flatMap(event -> EventOccurrences.within(event, fromInstant, toInstant, zone)
            .stream()
            .map(occurrence -> toResponse(event, details.get(event.getId()), occurrence)));
    Stream<EventResponse> personal = sharedEvents(familyId, userId, fromInstant, toInstant);
    List<EventResponse> events = Stream.concat(familyEvents, personal)
        .sorted(Comparator.comparing(EventResponse::start))
        .toList();
    return new EventListResponse(events);
  }

  /** CalendarController.getEvent가 부른다. */
  @Transactional(readOnly = true)
  public EventResponse getEvent(UUID familyId, UUID userId, UUID eventId) {
    familyAccess.requireActiveMember(familyId, userId);
    return toResponse(findEvent(familyId, eventId));
  }

  /** CalendarController.create가 부른다. 함께할 사람은 답 "모름"으로 넣고, 다른 가족에게 알린다. */
  @Transactional
  public EventResponse create(UUID familyId, UUID userId, EventRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    List<UUID> attendeeIds = requireActiveMembers(familyId, request.attendeeIds());
    CalendarEvent event = CalendarEvent.create(familyId, userId, Instant.now(clock));
    apply(event, request, userId, zoneOf(familyId));
    calendarEventRepository.save(event);
    eventAttendeeRepository.saveAll(
        attendeeIds.stream().map(attendeeId -> EventAttendee.invite(event.getId(), attendeeId)).toList());
    saveReminders(event.getId(), request.reminders());
    notifier.toOthers(familyId, new Notifier.Notice(
        NotificationKind.EVENT, userId, event.getId().toString(), "{actor} 새 일정을 올렸어요",
        EventReminderJob.describe(event, zoneOf(familyId))));
    return toResponse(event);
  }

  /**
   * CalendarController.update가 부른다. 가족 일정은 가족 누구나 고친다.
   * 함께할 사람은 계속 부르는 사람의 답을 지우지 않으려고 "빠진 사람만 지우고 새 사람만 넣는다". 미리 알림은 답이 없어서 지우고 다시 넣는다.
   */
  @Transactional
  public EventResponse update(UUID familyId, UUID userId, UUID eventId, EventRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    List<UUID> attendeeIds = requireActiveMembers(familyId, request.attendeeIds());
    CalendarEvent event = findEvent(familyId, eventId);
    apply(event, request, userId, zoneOf(familyId));
    calendarEventRepository.saveAndFlush(event);

    Set<UUID> wanted = new HashSet<>(attendeeIds);
    List<EventAttendee> existing = eventAttendeeRepository.findAllByEventIdIn(List.of(eventId));
    Set<UUID> kept = existing.stream()
        .map(EventAttendee::getUserId)
        .filter(wanted::contains)
        .collect(Collectors.toSet());
    List<EventAttendee> removed = existing.stream()
        .filter(attendee -> !wanted.contains(attendee.getUserId()))
        .toList();
    eventAttendeeRepository.deleteAll(removed);
    eventAttendeeRepository.saveAll(attendeeIds.stream()
        .filter(attendeeId -> !kept.contains(attendeeId))
        .map(attendeeId -> EventAttendee.invite(eventId, attendeeId))
        .toList());
    eventReminderRepository.deleteAllByEventId(eventId);
    saveReminders(eventId, request.reminders());
    return toResponse(findEvent(familyId, eventId));
  }

  /** CalendarController.delete가 부른다. 함께할 사람, 미리 알림, 댓글, 보낸 기록은 ON DELETE CASCADE로 같이 지워진다. */
  @Transactional
  public void delete(UUID familyId, UUID userId, UUID eventId) {
    familyAccess.requireActiveMember(familyId, userId);
    calendarEventRepository.delete(findEvent(familyId, eventId));
  }

  /** CalendarController.addComment가 부른다. */
  @Transactional
  public EventResponse addComment(UUID familyId, UUID userId, UUID eventId, String body) {
    familyAccess.requireActiveMember(familyId, userId);
    CalendarEvent event = findEvent(familyId, eventId);
    eventCommentRepository.save(EventComment.write(eventId, userId, body.strip(), Instant.now(clock)));
    return toResponse(event);
  }

  /** CalendarController.setMyAttendance가 부른다. 부르지 않은 사람도 답할 수 있다. 그때는 그 사람을 함께할 사람에 넣는다. */
  @Transactional
  public EventResponse setMyAttendance(UUID familyId, UUID userId, UUID eventId, AttendState state) {
    familyAccess.requireActiveMember(familyId, userId);
    CalendarEvent event = findEvent(familyId, eventId);
    EventAttendee attendee = eventAttendeeRepository.findByEventIdAndUserId(eventId, userId)
        .orElseGet(() -> EventAttendee.invite(eventId, userId));
    attendee.answer(state);
    eventAttendeeRepository.save(attendee);
    return toResponse(event);
  }

  /** 요청을 엔티티에 옮긴다. 하루 종일 일정은 날짜만 보고 가족 시간대 자정으로 맞춘다(앱이 보낸 시각과 시간대가 달라도 같은 날이 되게). */
  private void apply(CalendarEvent event, EventRequest request, UUID userId, ZoneId zone) {
    Instant start = request.start().toInstant();
    Instant end = request.end() == null ? null : request.end().toInstant();
    if (request.allDay()) {
      start = dayStart(request.start(), zone);
      end = request.end() == null ? null : dayStart(request.end(), zone);
    }
    if (end != null && end.isBefore(start)) {
      throw new CustomException(CalendarErrorCode.EVENT_RANGE_INVALID);
    }
    event.update(
        request.title().strip(),
        start,
        end,
        request.allDay(),
        blankToNull(request.location()),
        request.repeat(),
        userId,
        Instant.now(clock));
  }

  /** 하루 종일 일정은 보낸 날짜의 가족 시간대 자정으로 맞춘다. */
  private static Instant dayStart(OffsetDateTime value, ZoneId zone) {
    return value.toLocalDate().atStartOfDay(zone).toInstant();
  }

  /** 미리 알림을 저장한다. 같은 것을 두 번 보내도 한 줄만 넣는다. */
  private void saveReminders(UUID eventId, List<Reminder> reminders) {
    eventReminderRepository.saveAll(
        reminders.stream().distinct().map(reminder -> EventReminder.of(eventId, reminder)).toList());
  }

  private CalendarEvent findEvent(UUID familyId, UUID eventId) {
    return calendarEventRepository.findByIdAndFamilyId(eventId, familyId)
        .orElseThrow(() -> new CustomException(CalendarErrorCode.EVENT_NOT_FOUND));
  }

  /** 함께할 사람이 모두 지금 구성원인지 확인하고 중복을 뺀 목록을 돌려준다. */
  private List<UUID> requireActiveMembers(UUID familyId, List<UUID> userIds) {
    List<UUID> distinct = userIds.stream().distinct().toList();
    if (!new HashSet<>(familyAccess.activeMemberIds(familyId)).containsAll(distinct)) {
      throw new CustomException(CalendarErrorCode.EVENT_ATTENDEE_INVALID);
    }
    return distinct;
  }

  /** 가족 시간대. */
  private ZoneId zoneOf(UUID familyId) {
    return ZoneId.of(familyService.findFamily(familyId).getTimezone());
  }

  /** 지금 구성원이 나누기로 한 캘린더의 개인 일정. 바쁜 시간만 나눈 사람 것은 제목을 감춘다(본인에게는 보인다). */
  private Stream<EventResponse> sharedEvents(UUID familyId, UUID viewerId, Instant from, Instant to) {
    List<UUID> memberIds = familyAccess.activeMemberIds(familyId);
    List<UUID> calendarIds = linkedCalendarRepository.findAllByUserIdInAndSharedTrue(memberIds)
        .stream()
        .map(LinkedCalendar::getId)
        .toList();
    if (calendarIds.isEmpty()) {
      return Stream.empty();
    }
    Map<UUID, ShareVisibility> visibility = calendarShareSettingRepository.findAllByUserIdIn(memberIds)
        .stream()
        .collect(Collectors.toMap(CalendarShareSetting::getUserId, CalendarShareSetting::getVisibility));
    return sharedEventRepository.findOverlapping(calendarIds, from, to)
        .stream()
        .map(event -> {
          boolean busyOnly = !event.getUserId().equals(viewerId)
              && visibility.getOrDefault(event.getUserId(), ShareVisibility.TITLES) == ShareVisibility.BUSY_ONLY;
          return toResponse(event, busyOnly);
        });
  }

  /** 일정 하나에 붙는 하위 정보(미리 알림, 답, 댓글). */
  private record Details(
      List<Reminder> reminders, List<EventResponse.Attendance> attendance, List<EventResponse.Comment> comments) {
  }

  /** 여러 일정의 하위 정보를 테이블마다 한 번씩만 읽어 일정 id별로 묶는다(N+1 회피). */
  private Map<UUID, Details> detailsOf(List<CalendarEvent> events) {
    List<UUID> ids = events.stream().map(CalendarEvent::getId).toList();
    Map<UUID, List<Reminder>> reminders = eventReminderRepository.findAllByEventIdIn(ids)
        .stream()
        .collect(Collectors.groupingBy(
            EventReminder::getEventId, Collectors.mapping(EventReminder::getReminder, Collectors.toList())));
    Map<UUID, List<EventResponse.Attendance>> attendance = eventAttendeeRepository.findAllByEventIdIn(ids)
        .stream()
        .collect(Collectors.groupingBy(
            EventAttendee::getEventId,
            Collectors.mapping(
                attendee -> new EventResponse.Attendance(attendee.getUserId(), attendee.getState()),
                Collectors.toList())));
    Map<UUID, List<EventResponse.Comment>> comments = eventCommentRepository
        .findAllByEventIdInOrderByCreatedAtAsc(ids)
        .stream()
        .collect(Collectors.groupingBy(
            EventComment::getEventId,
            Collectors.mapping(
                comment -> new EventResponse.Comment(
                    comment.getId(), comment.getAuthorId(), comment.getBody(), comment.getCreatedAt()),
                Collectors.toList())));
    return ids.stream()
        .collect(Collectors.toMap(Function.identity(), id -> new Details(
            reminders.getOrDefault(id, List.of()),
            attendance.getOrDefault(id, List.of()),
            comments.getOrDefault(id, List.of()))));
  }

  /** 일정 하나의 응답(첫 회차 기준). 상세, 만들기, 고치기 응답에 쓴다. */
  private EventResponse toResponse(CalendarEvent event) {
    return toResponse(event, detailsOf(List.of(event)).get(event.getId()),
        new EventOccurrences.Occurrence(event.getStartAt(), event.getEndAt()));
  }

  /** 가족 일정 한 회차의 응답. 회차마다 시작과 끝만 다르고 나머지는 같은 일정 정보다. */
  private static EventResponse toResponse(
      CalendarEvent event, Details details, EventOccurrences.Occurrence occurrence) {
    return new EventResponse(
        event.getId(),
        event.getTitle(),
        occurrence.start(),
        occurrence.end(),
        event.isAllDay(),
        null,
        event.getLocation(),
        event.getRepeatRule(),
        details.reminders(),
        details.attendance(),
        details.comments(),
        false);
  }

  /** 개인 일정의 응답. 바쁨만 나눈 사람의 일정은 제목을 null로 비우고 busyOnly를 켠다. 앱은 "바쁨"으로 그린다. */
  private static EventResponse toResponse(SharedEvent event, boolean busyOnly) {
    return new EventResponse(
        event.getId(),
        busyOnly ? null : event.getTitle(),
        event.getStartAt(),
        event.getEndAt(),
        event.isAllDay(),
        event.getUserId(),
        null,
        RepeatRule.NONE,
        List.of(),
        List.of(),
        List.of(),
        busyOnly);
  }

  private static String blankToNull(String value) {
    if (value == null || value.isBlank()) {
      return null;
    }
    return value.strip();
  }
}
