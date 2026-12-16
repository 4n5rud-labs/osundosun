package com.osondoson.server.domain.calendar;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.osondoson.server.support.FamilyIntegrationTestSupport;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import org.junit.jupiter.api.Test;

class CalendarFlowIntegrationTest extends FamilyIntegrationTestSupport {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  @Test
  void weeklyEventExpandsAttendanceAndComments() throws Exception {
    TestFamily family = familyOf("cal-flow", "엄마", "아빠", "나");
    User mom = family.members()[0];
    User dad = family.members()[1];
    User me = family.members()[2];
    String base = "/api/v1/families/" + family.id() + "/events";
    LocalDate day = LocalDate.of(2026, 12, 1);
    ZonedDateTime start = day.atTime(19, 0).atZone(SEOUL);

    String eventId = read(callJson(mom, post(base),
            "{\"title\":\"가족 저녁\",\"start\":\"" + start.toOffsetDateTime() + "\",\"end\":\""
                + start.plusHours(2).toOffsetDateTime() + "\",\"allDay\":false,\"location\":\"본가\","
                + "\"repeat\":\"WEEKLY\",\"reminders\":[\"DAY_BEFORE\",\"DAY_BEFORE\"],"
                + "\"attendeeIds\":[\"" + dad.id() + "\",\"" + me.id() + "\"]}")
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.reminders.length()").value(1))
        .andExpect(jsonPath("$.attendance.length()").value(2))
        .andExpect(jsonPath("$.attendance[0].state").value("UNKNOWN")), "$.id");

    // 12월에는 1, 8, 15, 22, 29일 다섯 번 온다.
    call(me, get(base).param("from", "2026-12-01").param("to", "2026-12-31"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.events.length()").value(5))
        .andExpect(jsonPath("$.events[4].start").value(start.plusWeeks(4).toInstant().toString()));
    call(me, get(base).param("from", "2026-12-08").param("to", "2026-12-08"))
        .andExpect(jsonPath("$.events.length()").value(1));
    call(me, get(base).param("from", "2026-01-01").param("to", "2026-12-31"))
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("EVENT_QUERY_RANGE_INVALID"));

    callJson(me, put(base + "/" + eventId + "/attendance"), "{\"state\":\"LATE\"}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.attendance[?(@.memberId == '" + me.id() + "')].state").value("LATE"));
    callJson(dad, post(base + "/" + eventId + "/comments"), "{\"body\":\"갈비 사 갈게\"}")
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.comments[0].body").value("갈비 사 갈게"));

    // 고칠 때 계속 부르는 사람의 답은 남는다.
    callJson(dad, put(base + "/" + eventId),
            "{\"title\":\"가족 저녁\",\"start\":\"" + start.toOffsetDateTime() + "\",\"allDay\":false,"
                + "\"repeat\":\"NONE\",\"reminders\":[],\"attendeeIds\":[\"" + me.id() + "\"]}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.attendance.length()").value(1))
        .andExpect(jsonPath("$.attendance[0].state").value("LATE"))
        .andExpect(jsonPath("$.comments.length()").value(1));

    callJson(dad, post(base),
            "{\"title\":\"x\",\"start\":\"" + start.toOffsetDateTime() + "\",\"end\":\""
                + start.minusHours(1).toOffsetDateTime() + "\",\"allDay\":false,\"repeat\":\"NONE\","
                + "\"reminders\":[],\"attendeeIds\":[]}")
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("EVENT_RANGE_INVALID"));
  }

  @Test
  void sharedPersonalEventsRespectVisibility() throws Exception {
    TestFamily family = familyOf("cal-share", "엄마", "나");
    User mom = family.members()[0];
    User me = family.members()[1];
    ZonedDateTime start = LocalDate.of(2026, 12, 3).atTime(15, 0).atZone(SEOUL);

    callJson(me, put("/api/v1/me/calendar-share"),
            "{\"visibility\":\"BUSY_ONLY\",\"calendars\":[{\"deviceCalendarId\":\"g/1\",\"name\":\"회사\","
                + "\"source\":\"Google\",\"shared\":true},{\"deviceCalendarId\":\"g/2\",\"name\":\"개인\","
                + "\"source\":\"Google\",\"shared\":false}]}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.calendars.length()").value(2));

    String sync = "{\"from\":\"2026-12-01T00:00:00Z\",\"to\":\"2027-01-01T00:00:00Z\",\"events\":[{\"externalId\":\"e1\","
        + "\"title\":\"치과 예약\",\"start\":\"" + start.toInstant() + "\",\"end\":\"" + start.plusHours(1).toInstant()
        + "\",\"allDay\":false}]}";
    callJson(me, put("/api/v1/me/calendar-share/events").param("deviceCalendarId", "g/1"), sync)
        .andExpect(status().isNoContent());
    callJson(me, put("/api/v1/me/calendar-share/events").param("deviceCalendarId", "g/2"), sync)
        .andExpect(status().isConflict())
        .andExpect(jsonPath("$.code").value("LINKED_CALENDAR_NOT_SHARED"));

    String base = "/api/v1/families/" + family.id() + "/events";
    call(mom, get(base).param("from", "2026-12-01").param("to", "2026-12-31"))
        .andExpect(jsonPath("$.events.length()").value(1))
        .andExpect(jsonPath("$.events[0].busyOnly").value(true))
        .andExpect(jsonPath("$.events[0].title").doesNotExist())
        .andExpect(jsonPath("$.events[0].ownerId").value(me.id().toString()));
    call(me, get(base).param("from", "2026-12-01").param("to", "2026-12-31"))
        .andExpect(jsonPath("$.events[0].title").value("치과 예약"));

    // 나누기를 끄면 올라온 일정도 사라진다.
    callJson(me, put("/api/v1/me/calendar-share"),
            "{\"visibility\":\"TITLES\",\"calendars\":[{\"deviceCalendarId\":\"g/1\",\"name\":\"회사\","
                + "\"source\":\"Google\",\"shared\":false}]}")
        .andExpect(jsonPath("$.calendars.length()").value(1));
    call(mom, get(base).param("from", "2026-12-01").param("to", "2026-12-31"))
        .andExpect(jsonPath("$.events.length()").value(0));
  }
}
