package com.osondoson.server.domain.poll.repository;

import com.osondoson.server.domain.poll.entity.PollNudge;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface PollNudgeRepository extends JpaRepository<PollNudge, UUID> {

  /** 쿨다운(6시간) 안에 이미 재촉받은 기록. */
  List<PollNudge> findAllByPollIdAndCreatedAtAfter(UUID pollId, Instant after);
}
