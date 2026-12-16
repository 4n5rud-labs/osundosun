package com.osondoson.server.domain.calendar.repository;

import com.osondoson.server.domain.calendar.entity.SharedEvent;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface SharedEventRepository extends JpaRepository<SharedEvent, UUID> {

  @Query("select e from SharedEvent e where e.linkedCalendarId in :calendarIds "
      + "and e.startAt < :to and coalesce(e.endAt, e.startAt) >= :from")
  /** 기간 [from, to)와 겹치는 개인 일정. 끝이 없는 일정은 시작 시각으로 판단한다. */
  List<SharedEvent> findOverlapping(Collection<UUID> calendarIds, Instant from, Instant to);

  /** 앱이 올린 기간 안의 예전 일정을 지우고 새로 넣는다. */
  @Modifying(flushAutomatically = true, clearAutomatically = true)
  @Query("delete from SharedEvent e where e.linkedCalendarId = :calendarId "
      + "and e.startAt >= :from and e.startAt < :to")
  void deleteInWindow(UUID calendarId, Instant from, Instant to);

  /** 캘린더 나누기를 끄거나 목록에서 빠지면 그 캘린더에서 올라온 일정을 모두 지운다. */
  @Modifying(flushAutomatically = true, clearAutomatically = true)
  @Query("delete from SharedEvent e where e.linkedCalendarId = :calendarId")
  void deleteAllByLinkedCalendarId(UUID calendarId);
}
