package com.osondoson.server.domain.poll.repository;

import com.osondoson.server.domain.poll.entity.PollVote;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface PollVoteRepository extends JpaRepository<PollVote, UUID> {

  /** 여러 투표의 표를 한 번에 읽는다. 목록 화면에서 투표마다 조회하지 않으려는 것이다. */
  List<PollVote> findAllByPollIdInOrderByCreatedAtAsc(Collection<UUID> pollIds);

  /** 내 표를 모두 지운다. 표 바꾸기는 "지우고 다시 넣기"로 한다. flushAutomatically는 앞서 쌓인 변경을 먼저 반영해 순서가 꼬이지 않게 한다. */
  @Modifying(flushAutomatically = true)
  @Query("delete from PollVote v where v.pollId = :pollId and v.userId = :userId")
  void deleteAllByPollIdAndUserId(UUID pollId, UUID userId);
}
