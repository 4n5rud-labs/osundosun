package com.osondoson.server.domain.calendar.repository;

import com.osondoson.server.domain.calendar.entity.CalendarEvent;
import com.osondoson.server.domain.calendar.entity.RepeatRule;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface CalendarEventRepository extends JpaRepository<CalendarEvent, UUID> {

  /** id와 가족을 같이 조건에 넣어 다른 가족의 일정을 찾지 못하게 한다. */
  Optional<CalendarEvent> findByIdAndFamilyId(UUID id, UUID familyId);

  /**
   * 기간과 겹칠 수 있는 일정. 반복 일정은 시작이 기간 끝보다 앞이면 모두 가져와서 서비스가 펼친다.
   */
  @Query("select e from CalendarEvent e where e.familyId = :familyId and e.startAt < :to and ("
      + "e.repeatRule <> :none or coalesce(e.endAt, e.startAt) >= :from)")
  List<CalendarEvent> findCandidates(UUID familyId, Instant from, Instant to, RepeatRule none);

  /**
   * 미리 알림 스케줄러(EventReminderJob)가 1분마다 읽는 후보. 미리 알림이 있는 일정 중
   * 반복 일정은 모두, 한 번뿐인 일정은 시작이 (after, horizon] 안에 드는 것만 가져온다.
   * horizon은 지금 + 가장 긴 미리 알림(일주일)이다. 그보다 먼 일정은 아직 울릴 일이 없으므로 읽지 않는다.
   * 예전에는 앞으로의 모든 일정을 매분 읽어서, 일정이 쌓일수록 매분 읽는 양이 끝없이 늘었다.
   * 반복 일정은 끝나는 날이 없어서 모두 읽지만, 미리 알림을 단 반복 일정은 가족마다 몇 개 수준이다.
   */
  @Query("select e from CalendarEvent e where e.id in (select r.eventId from EventReminder r) "
      + "and (e.repeatRule <> :none or (e.startAt > :after and e.startAt <= :horizon))")
  List<CalendarEvent> findReminderCandidates(RepeatRule none, Instant after, Instant horizon);
}
