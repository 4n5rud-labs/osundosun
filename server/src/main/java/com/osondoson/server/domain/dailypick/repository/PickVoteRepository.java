package com.osondoson.server.domain.dailypick.repository;

import com.osondoson.server.domain.dailypick.entity.PickVote;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface PickVoteRepository extends JpaRepository<PickVote, UUID> {

  /** 여러 날의 표를 한 번에, 고른 순서대로(동점일 때 먼저 받은 사람을 앞에 두려고). */
  List<PickVote> findAllByDailyPickIdInOrderByCreatedAtAsc(Collection<UUID> dailyPickIds);

  /** 자정 전까지는 고른 사람과 이유를 바꿀 수 있다. 바꾸면 고른 시각도 새로 찍는다. */
  @Modifying(clearAutomatically = true)
  @Query(
      value = "INSERT INTO pick_vote (id, daily_pick_id, voter_id, target_id, reason, created_at) "
          + "VALUES (gen_random_uuid(), :dailyPickId, :voterId, :targetId, :reason, :now) "
          + "ON CONFLICT (daily_pick_id, voter_id) DO UPDATE SET target_id = EXCLUDED.target_id, "
          + "reason = EXCLUDED.reason, created_at = EXCLUDED.created_at",
      nativeQuery = true)
  void upsert(UUID dailyPickId, UUID voterId, UUID targetId, String reason, Instant now);
}
