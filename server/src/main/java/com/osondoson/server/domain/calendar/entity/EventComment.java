package com.osondoson.server.domain.calendar.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 일정 댓글. 고치기와 지우기는 아직 없다. */
@Entity
@Table(name = "event_comment")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class EventComment extends UuidEntity {

  public static final int BODY_MAX_LENGTH = 300;

  @Column(nullable = false)
  private UUID eventId;

  @Column(nullable = false)
  private UUID authorId;

  @Column(nullable = false, length = BODY_MAX_LENGTH)
  private String body;

  @Column(nullable = false)
  private Instant createdAt;

  /** 댓글 한 줄. */
  public static EventComment write(UUID eventId, UUID authorId, String body, Instant now) {
    EventComment comment = new EventComment();
    comment.eventId = eventId;
    comment.authorId = authorId;
    comment.body = body;
    comment.createdAt = now;
    return comment;
  }
}
