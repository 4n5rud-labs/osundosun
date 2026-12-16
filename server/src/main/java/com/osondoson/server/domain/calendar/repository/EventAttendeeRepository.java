package com.osondoson.server.domain.calendar.repository;

import com.osondoson.server.domain.calendar.entity.EventAttendee;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface EventAttendeeRepository extends JpaRepository<EventAttendee, UUID> {

  /** 여러 일정의 함께할 사람과 답을 한 번에. */
  List<EventAttendee> findAllByEventIdIn(Collection<UUID> eventIds);

  /** 일정의 함께할 사람을 모두 지운다. */
  @Modifying(flushAutomatically = true, clearAutomatically = true)
  @Query("delete from EventAttendee x where x.eventId = :eventId")
  void deleteAllByEventId(UUID eventId);

  /** 내 답 줄. 없으면 부르지 않은 사람이 처음 답하는 경우다. */
  Optional<EventAttendee> findByEventIdAndUserId(UUID eventId, UUID userId);
}
