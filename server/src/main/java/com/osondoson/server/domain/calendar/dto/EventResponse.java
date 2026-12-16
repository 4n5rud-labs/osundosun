package com.osondoson.server.domain.calendar.dto;

import com.osondoson.server.domain.calendar.entity.AttendState;
import com.osondoson.server.domain.calendar.entity.Reminder;
import com.osondoson.server.domain.calendar.entity.RepeatRule;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * ownerId가 null이면 가족 일정, 아니면 그 사람이 나눈 개인 일정이다.
 * 반복 일정은 기간 안의 날마다 한 번씩 오고, id는 같고 start와 end만 그날 것이다.
 * busyOnly면 title과 location이 null이고 앱은 "바빠요"를 보여 준다.
 */
public record EventResponse(
    UUID id,
    String title,
    Instant start,
    Instant end,
    boolean allDay,
    UUID ownerId,
    String location,
    RepeatRule repeat,
    List<Reminder> reminders,
    List<Attendance> attendance,
    List<Comment> comments,
    boolean busyOnly
) {

  public record Attendance(UUID memberId, AttendState state) {
  }

  public record Comment(UUID id, UUID authorId, String body, Instant createdAt) {
  }
}
