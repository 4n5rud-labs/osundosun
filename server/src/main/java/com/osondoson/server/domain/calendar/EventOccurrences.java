package com.osondoson.server.domain.calendar;

import com.osondoson.server.domain.calendar.entity.CalendarEvent;
import com.osondoson.server.domain.calendar.entity.RepeatRule;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;

/**
 * 반복 일정을 [from, to) 기간 안의 날들로 펼친다. 가족 시간대로 계산해서 서머타임이 있어도 같은 시각에 온다.
 * 매달 31일 일정은 짧은 달에 그달 마지막 날로 온다.
 */
final class EventOccurrences {

  /** 아주 오래된 반복 일정이 무한히 돌지 않게 막는 상한. */
  private static final int MAX_STEPS = 5_000;

  /** 일정의 한 회차. 끝이 없는 일정은 end가 null이다. */
  record Occurrence(Instant start, Instant end) {
  }

  private EventOccurrences() {
  }

  /**
   * 일정을 [from, to) 안의 회차들로 펼쳐 돌려준다. CalendarService.getEvents와 EventReminderJob가 부른다.
   * 반복 규칙을 DB에 RRULE처럼 두지 않고 매주, 매달, 매년 세 가지만 둔 이유: 가족 일정에 필요한 것은 이 정도이고,
   * 펼치기를 서버 한 곳에서 하면 앱은 받은 회차를 그리기만 하면 된다.
   * 가족 시간대의 ZonedDateTime으로 더하는 이유: Instant에 7일을 더하면 서머타임이 바뀌는 주에 한 시간 어긋난다.
   * 첫 회차부터 매번 더하지 않고 n번째를 바로 계산(first.plusMonths(n))하는 이유: 31일에서 시작한 매달 일정이
   * 2월에 28일로 줄어든 뒤 3월에도 28일로 남는 문제를 막는다.
   */
  static List<Occurrence> within(CalendarEvent event, Instant from, Instant to, ZoneId zone) {
    Duration length = event.getEndAt() == null
        ? Duration.ZERO
        : Duration.between(event.getStartAt(), event.getEndAt());
    List<Occurrence> occurrences = new ArrayList<>();
    if (event.getRepeatRule() == RepeatRule.NONE) {
      addIfOverlaps(occurrences, event.getStartAt(), length, event.getEndAt() != null, from, to);
      return occurrences;
    }
    ZonedDateTime first = event.getStartAt().atZone(zone);
    long skip = firstStep(event.getRepeatRule(), first, from.atZone(zone));
    for (long step = skip; step < skip + MAX_STEPS; step++) {
      Instant start = nth(event.getRepeatRule(), first, step).toInstant();
      if (!start.isBefore(to)) {
        break;
      }
      addIfOverlaps(occurrences, start, length, event.getEndAt() != null, from, to);
    }
    return occurrences;
  }

  /** 회차가 기간과 겹치면 목록에 넣는다. 끝이 없는 일정은 길이 0으로 본다. */
  private static void addIfOverlaps(
      List<Occurrence> occurrences, Instant start, Duration length, boolean hasEnd, Instant from, Instant to) {
    Instant end = start.plus(length);
    if (start.isBefore(to) && !end.isBefore(from)) {
      occurrences.add(new Occurrence(start, hasEnd ? end : null));
    }
  }

  /** 첫 회차에서 step번째 회차의 시작 시각. */
  private static ZonedDateTime nth(RepeatRule rule, ZonedDateTime first, long step) {
    if (rule == RepeatRule.WEEKLY) {
      return first.plusWeeks(step);
    }
    if (rule == RepeatRule.MONTHLY) {
      return first.plusMonths(step);
    }
    return first.plusYears(step);
  }

  /** 기간 시작 조금 앞에서부터 돌도록 건너뛸 횟수. 하루 넘게 걸리는 일정을 놓치지 않게 하나 더 앞에서 시작한다. */
  private static long firstStep(RepeatRule rule, ZonedDateTime first, ZonedDateTime from) {
    if (!from.isAfter(first)) {
      return 0;
    }
    ChronoUnit unit = ChronoUnit.YEARS;
    if (rule == RepeatRule.WEEKLY) {
      unit = ChronoUnit.WEEKS;
    } else if (rule == RepeatRule.MONTHLY) {
      unit = ChronoUnit.MONTHS;
    }
    return Math.max(0, unit.between(first, from) - 1);
  }
}
