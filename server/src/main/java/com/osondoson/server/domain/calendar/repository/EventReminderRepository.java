package com.osondoson.server.domain.calendar.repository;

import com.osondoson.server.domain.calendar.entity.EventReminder;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface EventReminderRepository extends JpaRepository<EventReminder, UUID> {

  /** 여러 일정의 미리 알림 설정을 한 번에. */
  List<EventReminder> findAllByEventIdIn(Collection<UUID> eventIds);

  /** 고치기 때 미리 알림을 "모두 지우고 다시 넣기"로 바꾼다. */
  @Modifying(flushAutomatically = true, clearAutomatically = true)
  @Query("delete from EventReminder x where x.eventId = :eventId")
  void deleteAllByEventId(UUID eventId);

  /** 처음 적은 쪽만 1을 받는다. 1을 받은 쪽만 알림을 보낸다. */
  @Modifying
  @Query(
      value = "INSERT INTO event_reminder_sent (event_id, occurrence_start, reminder) "
          + "VALUES (:eventId, :occurrenceStart, :reminder) ON CONFLICT DO NOTHING",
      nativeQuery = true)
  /**
   * 이 회차의 이 알림을 보냈다고 기록한다. 처음 기록한 요청만 1을 받는다.
   * 서버가 여러 대이거나 스케줄러가 겹쳐 돌아도 같은 알림이 두 번 가지 않게, 보내기 전에 DB 유니크 키로 "보낼 권리"를 먼저 차지한다.
   */
  int claimSent(UUID eventId, Instant occurrenceStart, String reminder);
}
