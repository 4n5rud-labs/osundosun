package com.osondoson.server.domain.steps.repository;

import com.osondoson.server.domain.steps.entity.StepDaily;
import java.time.Instant;
import java.time.LocalDate;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface StepDailyRepository extends JpaRepository<StepDaily, UUID> {

  /** 앱이 하루에도 여러 번 보내므로 같은 날은 덮어쓴다. */
  @Modifying
  @Query(
      value = "INSERT INTO step_daily (id, user_id, day, steps, updated_at) "
          + "VALUES (gen_random_uuid(), :userId, :day, :steps, :now) "
          + "ON CONFLICT (user_id, day) DO UPDATE SET steps = EXCLUDED.steps, updated_at = EXCLUDED.updated_at",
      nativeQuery = true)
  void upsert(UUID userId, LocalDate day, int steps, Instant now);

  /** 여러 사람의 기간 걸음. 오늘 화면과 주간 화면이 쓴다. */
  List<StepDaily> findAllByUserIdInAndDayBetween(Collection<UUID> userIds, LocalDate from, LocalDate to);

  /** from부터 지금까지 걸음 합계. 여정 위치 계산에 쓴다. 기록이 없으면 0(coalesce). */
  @Query("select coalesce(sum(s.steps), 0) from StepDaily s where s.userId in :userIds and s.day >= :from")
  long sumSince(Collection<UUID> userIds, LocalDate from);
}
