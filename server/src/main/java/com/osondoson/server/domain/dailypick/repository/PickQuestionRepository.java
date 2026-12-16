package com.osondoson.server.domain.dailypick.repository;

import com.osondoson.server.domain.dailypick.entity.PickQuestion;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface PickQuestionRepository extends JpaRepository<PickQuestion, UUID> {

  /** 이 가족이 아직 받지 않은 질문 하나를 무작위로. */
  @Query(
      value = "SELECT q.id FROM pick_question q WHERE q.active AND NOT EXISTS ("
          + "SELECT 1 FROM daily_pick d WHERE d.family_id = :familyId AND d.question_id = q.id) "
          + "ORDER BY random() LIMIT 1",
      nativeQuery = true)
  Optional<UUID> findUnusedRandom(UUID familyId);

  /** 질문을 다 돌았으면 가장 오래전에 받은 것들 중에서 다시 고른다. */
  @Query(
      value = "SELECT q.id FROM pick_question q LEFT JOIN ("
          + "SELECT question_id, max(day) AS last_day FROM daily_pick WHERE family_id = :familyId "
          + "GROUP BY question_id) used ON used.question_id = q.id "
          + "WHERE q.active ORDER BY used.last_day NULLS FIRST, random() LIMIT 1",
      nativeQuery = true)
  Optional<UUID> findLeastRecent(UUID familyId);
}
