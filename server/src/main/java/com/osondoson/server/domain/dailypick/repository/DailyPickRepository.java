package com.osondoson.server.domain.dailypick.repository;

import com.osondoson.server.domain.dailypick.entity.DailyPick;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface DailyPickRepository extends JpaRepository<DailyPick, UUID> {

  /** 그날의 질문 줄. */
  Optional<DailyPick> findByFamilyIdAndDay(UUID familyId, LocalDate day);

  /** 기간의 질문 줄, 최근 날부터. */
  List<DailyPick> findAllByFamilyIdAndDayBetweenOrderByDayDesc(UUID familyId, LocalDate from, LocalDate to);

  /** 가족 둘이 동시에 처음 열어도 그날 질문은 하나다. 늦은 쪽은 아무 일도 하지 않는다. */
  @Modifying
  @Query(
      value = "INSERT INTO daily_pick (id, family_id, day, question_id, created_at) "
          + "VALUES (gen_random_uuid(), :familyId, :day, :questionId, :now) "
          + "ON CONFLICT (family_id, day) DO NOTHING",
      nativeQuery = true)
  void insertIfAbsent(UUID familyId, LocalDate day, UUID questionId, Instant now);
}
