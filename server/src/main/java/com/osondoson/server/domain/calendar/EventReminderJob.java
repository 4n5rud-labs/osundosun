package com.osondoson.server.domain.calendar;

import com.osondoson.server.domain.calendar.entity.CalendarEvent;
import com.osondoson.server.domain.calendar.entity.EventAttendee;
import com.osondoson.server.domain.calendar.entity.EventReminder;
import com.osondoson.server.domain.calendar.entity.Reminder;
import com.osondoson.server.domain.calendar.entity.RepeatRule;
import com.osondoson.server.domain.calendar.repository.CalendarEventRepository;
import com.osondoson.server.domain.calendar.repository.EventAttendeeRepository;
import com.osondoson.server.domain.calendar.repository.EventReminderRepository;
import com.osondoson.server.domain.family.FamilyAccess;
import com.osondoson.server.domain.family.entity.Family;
import com.osondoson.server.domain.family.repository.FamilyRepository;
import com.osondoson.server.domain.notification.Notifier;
import com.osondoson.server.domain.notification.entity.NotificationKind;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * 일정 미리 알림. 1분마다 지난 15분 안에 울릴 차례였던 알림을 찾아 보낸다(서버가 잠깐 꺼져도 놓치지 않게).
 * 보낸 기록을 회차마다 남겨서 두 번 보내지 않는다.
 * 하루 종일 일정은 그날 오전 9시를 시작으로 친다(정각 알림이 자정에 울리지 않게).
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class EventReminderJob {

  static final Duration LOOKBACK = Duration.ofMinutes(15);
  /** 가장 긴 미리 알림(WEEK_BEFORE). 한 번뿐인 일정은 지금부터 이만큼 안에 시작하는 것만 후보로 읽는다. */
  static final Duration LONGEST_LEAD = Duration.ofDays(7);
  private static final Duration ALL_DAY_BASE = Duration.ofHours(9);
  private static final DateTimeFormatter WHEN =
      DateTimeFormatter.ofPattern("M월 d일 (E) a h:mm", Locale.KOREAN);
  private static final DateTimeFormatter DAY =
      DateTimeFormatter.ofPattern("M월 d일 (E)", Locale.KOREAN);

  private final CalendarEventRepository calendarEventRepository;
  private final EventReminderRepository eventReminderRepository;
  private final EventAttendeeRepository eventAttendeeRepository;
  private final FamilyAccess familyAccess;
  private final FamilyRepository familyRepository;
  private final Notifier notifier;
  private final TransactionTemplate transactionTemplate;

  /**
   * ScheduledJobs.remindEvents가 1분마다 부른다. 지난 15분 안에 울릴 차례였던 미리 알림을 모두 보낸다.
   * 후보 일정, 그 설정, 함께할 사람, 가족 시간대를 각각 한 번에 읽는다(일정마다 가족을 다시 읽던 N+1을 없앴다).
   * 일정 하나씩 따로 트랜잭션으로 처리하고 예외를 그 일정에서 멈추는 이유: 전체를 한 트랜잭션으로 묶으면
   * 잘못된 일정 하나(예: 깨진 시간대)가 매분 전체를 실패시켜, 그동안 모든 가족의 알림이 15분 창을 넘겨 사라진다.
   * 보낸 기록(claimSent)은 일정마다 커밋되므로, 다음 실행이 같은 회차를 다시 보내지 않는다.
   */
  public void runAt(Instant now) {
    Instant from = now.minus(LOOKBACK);
    List<CalendarEvent> events =
        calendarEventRepository.findReminderCandidates(RepeatRule.NONE, from, now.plus(LONGEST_LEAD));
    if (events.isEmpty()) {
      return;
    }
    List<UUID> eventIds = events.stream().map(CalendarEvent::getId).toList();
    Map<UUID, List<Reminder>> reminders = eventReminderRepository.findAllByEventIdIn(eventIds)
        .stream()
        .collect(Collectors.groupingBy(
            EventReminder::getEventId, Collectors.mapping(EventReminder::getReminder, Collectors.toList())));
    Map<UUID, List<UUID>> attendees = eventAttendeeRepository.findAllByEventIdIn(eventIds)
        .stream()
        .collect(Collectors.groupingBy(
            EventAttendee::getEventId, Collectors.mapping(EventAttendee::getUserId, Collectors.toList())));
    Set<UUID> familyIds = events.stream().map(CalendarEvent::getFamilyId).collect(Collectors.toSet());
    Map<UUID, Family> families = familyRepository.findAllById(familyIds)
        .stream()
        .filter(family -> !family.isDeleted())
        .collect(Collectors.toMap(Family::getId, Function.identity()));
    for (CalendarEvent event : events) {
      Family family = families.get(event.getFamilyId());
      if (family == null) {
        continue;
      }
      try {
        transactionTemplate.executeWithoutResult(status -> {
          ZoneId zone = ZoneId.of(family.getTimezone());
          for (Reminder reminder : reminders.getOrDefault(event.getId(), List.of())) {
            remindIfDue(event, reminder, zone, from, now, attendees.getOrDefault(event.getId(), List.of()));
          }
        });
      } catch (RuntimeException exception) {
        log.warn("일정 미리 알림을 보내지 못했습니다. eventId={}", event.getId(), exception);
      }
    }
  }

  /**
   * 한 일정의 한 미리 알림을 처리한다. 울릴 때가 (from, now]에 드는 회차를 찾아 보낸다.
   * 일정을 만들기 전에 이미 지난 알림(예: 2시간 뒤 일정에 하루 전 알림)은 보내지 않는다.
   * 함께할 사람을 정하지 않은 일정은 가족 모두에게 보낸다.
   */
  private void remindIfDue(
      CalendarEvent event, Reminder reminder, ZoneId zone, Instant from, Instant now, List<UUID> attendeeIds) {
    Duration lead = leadOf(reminder);
    Duration base = event.isAllDay() ? ALL_DAY_BASE : Duration.ZERO;
    // 울리는 때 = 회차 시작 + base - lead 가 (from, now]에 들면 보낸다.
    Instant startFrom = from.plus(lead).minus(base);
    Instant startTo = now.plus(lead).minus(base);
    List<EventOccurrences.Occurrence> due = EventOccurrences.within(event, startFrom, startTo.plusMillis(1), zone)
        .stream()
        .filter(occurrence -> occurrence.start().isAfter(startFrom) && !occurrence.start().isAfter(startTo))
        .filter(occurrence -> !occurrence.start().plus(base).minus(lead).isBefore(event.getCreatedAt()))
        .toList();
    for (EventOccurrences.Occurrence occurrence : due) {
      if (eventReminderRepository.claimSent(event.getId(), occurrence.start(), reminder.name()) != 1) {
        continue;
      }
      List<UUID> recipients = attendeeIds;
      if (recipients.isEmpty()) {
        recipients = familyAccess.activeMemberIds(event.getFamilyId());
      }
      notifier.toMembers(event.getFamilyId(), recipients, new Notifier.Notice(
          NotificationKind.EVENT, null, event.getId().toString(),
          titleOf(reminder, event.getTitle()), describe(event, occurrence.start(), zone)));
    }
  }

  /** 첫 회차 기준 설명. CalendarService.create가 "새 일정을 올렸어요" 알림 본문에 쓴다. */
  static String describe(CalendarEvent event, ZoneId zone) {
    return describe(event, event.getStartAt(), zone);
  }

  /** "11월 5일 (수) 오후 3:00, 서울대병원"처럼. 하루 종일이면 시간은 뺀다. */
  static String describe(CalendarEvent event, Instant start, ZoneId zone) {
    String when;
    if (event.isAllDay()) {
      when = DAY.format(start.atZone(zone));
    } else {
      when = WHEN.format(start.atZone(zone));
    }
    if (event.getLocation() == null) {
      return when;
    }
    return when + ", " + event.getLocation();
  }

  /** 알림 제목. 미리 알림 종류마다 말을 바꾼다. */
  private static String titleOf(Reminder reminder, String title) {
    return switch (reminder) {
      case AT_TIME -> "지금 " + title + " 일정이에요";
      case THREE_HOURS -> "3시간 뒤에 " + title + " 일정이 있어요";
      case DAY_BEFORE -> "내일 " + title + " 일정이 있어요";
      case WEEK_BEFORE -> "일주일 뒤에 " + title + " 일정이 있어요";
    };
  }

  /** 미리 알림이 일정 시작보다 얼마나 앞서 울리는지. */
  private static Duration leadOf(Reminder reminder) {
    return switch (reminder) {
      case AT_TIME -> Duration.ZERO;
      case THREE_HOURS -> Duration.ofHours(3);
      case DAY_BEFORE -> Duration.ofDays(1);
      case WEEK_BEFORE -> Duration.ofDays(7);
    };
  }
}
