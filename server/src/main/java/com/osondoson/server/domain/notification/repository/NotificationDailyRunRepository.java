package com.osondoson.server.domain.notification.repository;

import java.time.LocalDate;
import java.util.UUID;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.Repository;

public interface NotificationDailyRunRepository extends Repository<DailyRunMarker, DailyRunMarker.Key> {

  /** 처음 적은 쪽만 1을 받는다. 1을 받은 쪽만 그날 알림을 보낸다. */
  @Modifying
  @Query(
      value = "INSERT INTO notification_daily_run (family_id, kind, day) VALUES (:familyId, :kind, :day) "
          + "ON CONFLICT DO NOTHING",
      nativeQuery = true)
  int claim(UUID familyId, String kind, LocalDate day);
}
