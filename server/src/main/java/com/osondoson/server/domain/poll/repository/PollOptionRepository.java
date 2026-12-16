package com.osondoson.server.domain.poll.repository;

import com.osondoson.server.domain.poll.entity.PollOption;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface PollOptionRepository extends JpaRepository<PollOption, UUID> {

  /** 여러 투표의 선택지를 한 번에, 정한 순서대로 읽는다. */
  List<PollOption> findAllByPollIdInOrderBySortOrderAsc(Collection<UUID> pollIds);

  List<PollOption> findAllByPollIdOrderBySortOrderAsc(UUID pollId);
}
