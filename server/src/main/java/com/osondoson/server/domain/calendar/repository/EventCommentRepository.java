package com.osondoson.server.domain.calendar.repository;

import com.osondoson.server.domain.calendar.entity.EventComment;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface EventCommentRepository extends JpaRepository<EventComment, UUID> {

  /** 여러 일정의 댓글을 한 번에, 쓴 순서대로. */
  List<EventComment> findAllByEventIdInOrderByCreatedAtAsc(Collection<UUID> eventIds);

  /** 일정의 댓글을 모두 지운다. */
  @Modifying(flushAutomatically = true, clearAutomatically = true)
  @Query("delete from EventComment x where x.eventId = :eventId")
  void deleteAllByEventId(UUID eventId);
}
