package com.osondoson.server.domain.calendar.repository;

import com.osondoson.server.domain.calendar.entity.LinkedCalendar;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface LinkedCalendarRepository extends JpaRepository<LinkedCalendar, UUID> {

  /** 내 폰 캘린더 목록(이름 순). */
  List<LinkedCalendar> findAllByUserIdOrderByNameAsc(UUID userId);

  /** 폰 캘린더 id로 내 연결 줄을 찾는다. */
  Optional<LinkedCalendar> findByUserIdAndDeviceCalendarId(UUID userId, String deviceCalendarId);

  /** 가족 구성원이 나누기로 한 캘린더만. */
  List<LinkedCalendar> findAllByUserIdInAndSharedTrue(Collection<UUID> userIds);
}
