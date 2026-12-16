package com.osondoson.server.domain.notification;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.containsInAnyOrder;
import static org.hamcrest.Matchers.hasSize;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.osondoson.server.domain.anniversary.AnniversaryReminderJob;
import com.osondoson.server.domain.calendar.EventReminderJob;
import com.osondoson.server.domain.dailypick.PickOpenJob;
import com.osondoson.server.domain.notification.push.LoggingPushSender;
import com.osondoson.server.domain.notification.push.PushDispatcher;
import com.osondoson.server.support.FamilyIntegrationTestSupport;
import com.osondoson.server.support.MutableClock;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

class NotificationFlowIntegrationTest extends FamilyIntegrationTestSupport {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final String QUIET_OFF = "{\"dailyPick\":true,\"familyStatus\":true,\"reactions\":true,"
      + "\"events\":true,\"album\":true,\"quietHours\":false,\"quietStartHour\":22,\"quietEndHour\":7}";

  @Autowired
  private PushDispatcher pushDispatcher;

  @Autowired
  private LoggingPushSender pushSender;

  @Autowired
  private PickOpenJob pickOpenJob;

  @Autowired
  private AnniversaryReminderJob anniversaryReminderJob;

  @Autowired
  private EventReminderJob eventReminderJob;

  private static final String INBOX = "/api/v1/me/notifications";

  /** 테스트 시계는 멈춰 있어서, 최신순을 보려면 알림 사이에 시간을 조금 보낸다. */
  private void tick() {
    ((MutableClock) clock).advance(Duration.ofSeconds(1));
  }

  private long countSentTo(String token) {
    return pushSender.sent().stream().filter(sent -> sent.token().equals(token)).count();
  }

  @Test
  void newMemberStatusNicknameAndReadAll() throws Exception {
    TestFamily family = familyOf("noti-flow", "박순자", "나");
    tick();
    User mom = family.members()[0];
    User me = family.members()[1];

    call(mom, get(INBOX))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.notifications.length()").value(1))
        .andExpect(jsonPath("$.notifications[0].kind").value("NEW_MEMBER"))
        .andExpect(jsonPath("$.notifications[0].title").value("나님이 들어왔어요. 뭐라고 부를까요?"))
        .andExpect(jsonPath("$.notifications[0].actorId").value(me.id().toString()))
        .andExpect(jsonPath("$.notifications[0].unread").value(true));

    // 나는 엄마를 "엄마"라고 부른다. 상태 알림 글은 내 호칭으로 온다.
    callJson(me, put("/api/v1/families/" + family.id() + "/nicknames"),
            "{\"nicknames\":[{\"targetUserId\":\"" + mom.id() + "\",\"nickname\":\"엄마\"}]}")
        .andExpect(status().isOk());
        tick();
    callJson(mom, put("/api/v1/me/status"),
            "{\"options\":[\"HOSPITAL\",\"CALL_OK\"],\"duration\":\"TODAY\",\"note\":\"정기검진이라 걱정 마\"}")
        .andExpect(status().isOk());
        tick();
    call(me, get(INBOX))
        .andExpect(jsonPath("$.notifications.length()").value(1))
        .andExpect(jsonPath("$.notifications[0].kind").value("STATUS"))
        .andExpect(jsonPath("$.notifications[0].title").value("엄마가 상태를 바꿨어요"))
        .andExpect(jsonPath("$.notifications[0].detail").value("병원 가는 중, 통화 괜찮아요, \"정기검진이라 걱정 마\""));
    // 상태를 비우면 알리지 않는다.
    callJson(mom, put("/api/v1/me/status"), "{\"options\":[],\"duration\":\"UNTIL_CHANGED\"}")
        .andExpect(status().isOk());
        tick();

    call(me, post("/api/v1/families/" + family.id() + "/statuses/" + mom.id() + "/heart"))
        .andExpect(status().is2xxSuccessful());
        tick();
    // 엄마는 나를 호칭 없이 본명으로 부른다. 받침이 없으니 "가"가 붙는다.
    call(mom, get(INBOX).param("familyId", family.id()))
        .andExpect(jsonPath("$.notifications[0].kind").value("REACTION"))
        .andExpect(jsonPath("$.notifications[0].title").value("나가 내 상태에 하트를 보냈어요"));

    call(mom, get(INBOX + "/unread"))
        .andExpect(jsonPath("$.hasUnread").value(true))
        .andExpect(jsonPath("$.count").value(2));
    call(mom, post(INBOX + "/read-all")).andExpect(jsonPath("$.hasUnread").value(false));
    call(mom, get(INBOX + "/unread")).andExpect(jsonPath("$.count").value(0));
    call(mom, get(INBOX)).andExpect(jsonPath("$.notifications[0].unread").value(false));
  }

  @Test
  void settingsAndPushDelivery() throws Exception {
    TestFamily family = familyOf("noti-push", "아빠", "나");
    tick();
    User dad = family.members()[0];
    User me = family.members()[1];

    call(me, get("/api/v1/me/notification-settings"))
        .andExpect(jsonPath("$.reactions").value(true))
        .andExpect(jsonPath("$.quietHours").value(true))
        .andExpect(jsonPath("$.quietStartHour").value(22))
        .andExpect(jsonPath("$.quietEndHour").value(7));
    callJson(me, put("/api/v1/me/notification-settings"), QUIET_OFF.replace("22", "24"))
        .andExpect(status().isBadRequest());
    callJson(me, put("/api/v1/me/notification-settings"), QUIET_OFF)
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.quietHours").value(false));

    callJson(me, put("/api/v1/me/devices"),
            "{\"deviceId\":\"device-1\",\"token\":\"fcm-token-noti-push\",\"platform\":\"ANDROID\"}")
        .andExpect(status().isNoContent());
    call(dad, post("/api/v1/families/" + family.id() + "/statuses/" + me.id() + "/heart"))
        .andExpect(status().is2xxSuccessful());
        tick();
    pushDispatcher.dispatch();
    assertThat(pushSender.sent())
        .anySatisfy(sent -> {
          assertThat(sent.token()).isEqualTo("fcm-token-noti-push");
          assertThat(sent.message().title()).isEqualTo("아빠가 내 상태에 하트를 보냈어요");
          assertThat(sent.message().data()).containsEntry("kind", "REACTION")
              .containsEntry("familyId", family.id());
        });

    // 하트와 한마디 알림을 끄면 푸시는 안 가고 알림함에는 남는다.
    callJson(me, put("/api/v1/me/notification-settings"), QUIET_OFF.replace("\"reactions\":true", "\"reactions\":false"))
        .andExpect(jsonPath("$.reactions").value(false));
    long before = countSentTo("fcm-token-noti-push");
    callJson(dad, post("/api/v1/families/" + family.id() + "/statuses/" + me.id() + "/reply"), "{\"text\":\"밥 먹었어?\"}")
        .andExpect(status().is2xxSuccessful());
        tick();
    pushDispatcher.dispatch();
    assertThat(countSentTo("fcm-token-noti-push")).isEqualTo(before);
    call(me, get(INBOX))
        .andExpect(jsonPath("$.notifications[0].title").value("아빠가 내 상태에 한마디를 남겼어요"))
        .andExpect(jsonPath("$.notifications[0].detail").value("밥 먹었어?"));

    // 같은 휴대폰에서 다른 계정으로 로그인하면 토큰은 새 계정 것만 남는다.
    callJson(dad, put("/api/v1/me/devices"),
            "{\"deviceId\":\"device-1\",\"token\":\"fcm-token-noti-push\",\"platform\":\"ANDROID\"}")
        .andExpect(status().isNoContent());
    callJson(me, put("/api/v1/me/notification-settings"), QUIET_OFF).andExpect(status().isOk());
    before = countSentTo("fcm-token-noti-push");
    call(dad, post("/api/v1/families/" + family.id() + "/statuses/" + me.id() + "/heart"));
    tick();
    pushDispatcher.dispatch();
    assertThat(countSentTo("fcm-token-noti-push")).isEqualTo(before);

    call(dad, delete("/api/v1/me/devices/device-1")).andExpect(status().isNoContent());
  }

  @Test
  void pollEventAndDailyPickNotices() throws Exception {
    TestFamily family = familyOf("noti-content", "엄마", "아빠");
    tick();
    User mom = family.members()[0];
    User dad = family.members()[1];
    String base = "/api/v1/families/" + family.id();

    String pollId = read(callJson(mom, post(base + "/polls"),
            "{\"question\":\"설에 뭐 먹을까?\",\"options\":[\"갈비찜\",\"잡채\"],\"multiple\":false,\"allowAdd\":true}")
        .andExpect(status().isCreated()), "$.id");
        tick();
    call(dad, get(INBOX))
        .andExpect(jsonPath("$.notifications[0].kind").value("POLL"))
        .andExpect(jsonPath("$.notifications[0].title").value("엄마가 투표를 열었어요"))
        .andExpect(jsonPath("$.notifications[0].detail").value("설에 뭐 먹을까?"))
        .andExpect(jsonPath("$.notifications[0].targetId").value(pollId));
    call(mom, post(base + "/polls/" + pollId + "/nudge")).andExpect(status().isOk());
    tick();
    call(dad, get(INBOX)).andExpect(jsonPath("$.notifications[0].title").value("엄마가 투표를 기다리고 있어요"));

    ZonedDateTime start = ZonedDateTime.of(2027, 1, 20, 18, 30, 0, 0, SEOUL);
    callJson(dad, post(base + "/events"),
            "{\"title\":\"가족 저녁\",\"start\":\"" + start.toOffsetDateTime() + "\",\"allDay\":false,"
                + "\"location\":\"본가\",\"repeat\":\"NONE\",\"reminders\":[],\"attendeeIds\":[]}")
        .andExpect(status().isCreated());
        tick();
    call(mom, get(INBOX))
        .andExpect(jsonPath("$.notifications[0].kind").value("EVENT"))
        .andExpect(jsonPath("$.notifications[0].title").value("아빠가 새 일정을 올렸어요"))
        .andExpect(jsonPath("$.notifications[0].detail").value("1월 20일 (수) 오후 6:30, 본가"));

    // 둘 다 고르면 먼저 고른 사람에게 결과가 다 모였다고 알린다. 골랐던 걸 바꿔도 다시 알리지 않는다.
    callJson(mom, put(base + "/daily-pick/today/vote"), "{\"memberId\":\"" + dad.id() + "\"}").andExpect(status().isOk());
    tick();
    callJson(dad, put(base + "/daily-pick/today/vote"), "{\"memberId\":\"" + mom.id() + "\"}").andExpect(status().isOk());
    tick();
    callJson(dad, put(base + "/daily-pick/today/vote"), "{\"memberId\":\"" + dad.id() + "\"}").andExpect(status().isOk());
    tick();
    call(mom, get(INBOX))
        .andExpect(jsonPath("$.notifications[0].kind").value("PICK_RESULT"))
        .andExpect(jsonPath("$.notifications[0].title").value("오늘의 한 명 결과가 다 모였어요"))
        .andExpect(jsonPath("$.notifications[1].kind").value("EVENT"));
    call(dad, get(INBOX)).andExpect(jsonPath("$.notifications[0].kind").value("POLL"));
  }

  @Test
  void morningQuestionAnniversaryAndEventReminders() throws Exception {
    TestFamily family = familyOf("noti-schedule", "엄마", "나");
    tick();
    User mom = family.members()[0];
    User me = family.members()[1];
    String base = "/api/v1/families/" + family.id();
    LocalDate today = LocalDate.ofInstant(Instant.now(clock), SEOUL);
    Instant tenAm = today.atTime(10, 0).atZone(SEOUL).toInstant();

    // 일주일 뒤 기념일: 나는 일주일 전 알림을 끈다.
    LocalDate weekLater = today.plusDays(7);
    callJson(mom, post(base + "/anniversaries"),
            "{\"title\":\"결혼기념일\",\"kind\":\"WEDDING\",\"memberIds\":[],\"month\":" + weekLater.getMonthValue()
                + ",\"day\":" + weekLater.getDayOfMonth() + ",\"lunar\":false}")
        .andExpect(status().isCreated());
        tick();
    callJson(mom, post(base + "/anniversaries"),
            "{\"title\":\"엄마 생신\",\"kind\":\"BIRTHDAY\",\"memberIds\":[\"" + mom.id() + "\"],\"month\":"
                + today.getMonthValue() + ",\"day\":" + today.getDayOfMonth() + ",\"lunar\":false}")
        .andExpect(status().isCreated());
        tick();
    callJson(me, put(base + "/anniversaries/settings"), "{\"remindWeekBefore\":false}").andExpect(status().isOk());

    // 9시 전에는 보내지 않고, 9시 뒤에는 하루 한 번만 보낸다.
    pickOpenJob.runAt(today.atTime(8, 0).atZone(SEOUL).toInstant());
    anniversaryReminderJob.runAt(today.atTime(8, 0).atZone(SEOUL).toInstant());
    call(me, get(INBOX)).andExpect(jsonPath("$.notifications.length()").value(0));
    pickOpenJob.runAt(tenAm);
    pickOpenJob.runAt(tenAm.plus(Duration.ofHours(1)));
    anniversaryReminderJob.runAt(tenAm);
    anniversaryReminderJob.runAt(tenAm.plus(Duration.ofHours(1)));
    tick();

    call(me, get(INBOX))
        .andExpect(jsonPath("$.notifications.length()").value(2))
        .andExpect(jsonPath("$.notifications[?(@.kind == 'PICK_OPEN')].title").value("오늘의 질문이 도착했어요"))
        .andExpect(jsonPath("$.notifications[?(@.kind == 'ANNIVERSARY')].title").value("오늘은 엄마 생신이에요"));
    call(mom, get(INBOX))
        .andExpect(jsonPath("$.notifications[?(@.kind == 'ANNIVERSARY')].title")
            .value(containsInAnyOrder("오늘은 엄마 생신이에요", "결혼기념일이 일주일 남았어요")));

    // 3시간 전 알림: 울릴 때 한 번만, 함께할 사람에게만 간다.
    Instant now = Instant.now(clock);
    ZonedDateTime start = now.plus(Duration.ofHours(3)).plus(Duration.ofMinutes(2)).atZone(SEOUL).withNano(0);
    String eventId = read(callJson(mom, post(base + "/events"),
            "{\"title\":\"병원\",\"start\":\"" + start.toOffsetDateTime() + "\",\"allDay\":false,"
                + "\"repeat\":\"NONE\",\"reminders\":[\"THREE_HOURS\"],\"attendeeIds\":[\"" + mom.id() + "\"]}")
        .andExpect(status().isCreated()), "$.id");
        tick();
    eventReminderJob.runAt(now);
    eventReminderJob.runAt(now.plus(Duration.ofMinutes(3)));
    eventReminderJob.runAt(now.plus(Duration.ofMinutes(4)));
    call(mom, get(INBOX))
        .andExpect(jsonPath("$.notifications[0].kind").value("EVENT"))
        .andExpect(jsonPath("$.notifications[0].title").value("3시간 뒤에 병원 일정이 있어요"))
        .andExpect(jsonPath("$.notifications[0].targetId").value(eventId))
        .andExpect(jsonPath("$.notifications[?(@.title == '3시간 뒤에 병원 일정이 있어요')]", hasSize(1)));
    call(me, get(INBOX))
        .andExpect(jsonPath("$.notifications[0].kind").value("EVENT"))
        .andExpect(jsonPath("$.notifications[0].title").value("엄마가 새 일정을 올렸어요"));
  }
}
