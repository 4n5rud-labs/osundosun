package com.osondoson.server.domain.notification;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.osondoson.server.domain.notification.push.LoggingPushSender;
import com.osondoson.server.domain.notification.push.PushDispatcher;
import com.osondoson.server.support.FamilyIntegrationTestSupport;
import com.osondoson.server.support.MutableClock;
import java.time.Duration;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

class StatusMergeIntegrationTest extends FamilyIntegrationTestSupport {

  private static final String QUIET_OFF = "{\"dailyPick\":true,\"familyStatus\":true,\"reactions\":true,"
      + "\"events\":true,\"album\":true,\"quietHours\":false,\"quietStartHour\":22,\"quietEndHour\":7}";

  @Autowired
  private PushDispatcher pushDispatcher;

  @Autowired
  private LoggingPushSender pushSender;

  private void advance(Duration duration) {
    ((MutableClock) clock).advance(duration);
  }

  private long sentTo(String token) {
    return pushSender.sent().stream().filter(sent -> sent.token().equals(token)).count();
  }

  @Test
  void rapidStatusChangesBecomeOneNotificationAndOnePush() throws Exception {
    TestFamily family = familyOf("status-merge", "엄마", "나");
    User mom = family.members()[0];
    User me = family.members()[1];
    callJson(me, put("/api/v1/me/notification-settings"), QUIET_OFF).andExpect(status().isOk());
    callJson(me, put("/api/v1/me/devices"),
            "{\"deviceId\":\"device-1\",\"token\":\"fcm-status-merge\",\"platform\":\"ANDROID\"}")
        .andExpect(status().isNoContent());

    callJson(mom, put("/api/v1/me/status"), "{\"options\":[\"WORKING\"],\"duration\":\"TODAY\"}")
        .andExpect(status().isOk());
    advance(Duration.ofMinutes(1));
    callJson(mom, put("/api/v1/me/status"), "{\"options\":[\"MOVING\"],\"duration\":\"TODAY\"}")
        .andExpect(status().isOk());
    advance(Duration.ofSeconds(1));
    pushDispatcher.dispatch();
    assertThat(sentTo("fcm-status-merge")).isEqualTo(1);

    // 이미 푸시가 나간 뒤 창 안에서 또 바꾸면 알림함만 고친다.
    advance(Duration.ofMinutes(2));
    callJson(mom, put("/api/v1/me/status"), "{\"options\":[\"EATING\"],\"duration\":\"TODAY\"}")
        .andExpect(status().isOk());
    advance(Duration.ofSeconds(1));
    pushDispatcher.dispatch();
    assertThat(sentTo("fcm-status-merge")).isEqualTo(1);
    call(me, get("/api/v1/me/notifications"))
        .andExpect(jsonPath("$.notifications[?(@.kind == 'STATUS')].detail").value("밥 먹는 중"))
        .andExpect(jsonPath("$.notifications.length()").value(1));

    // 창이 지나면 다시 따로 알린다.
    advance(Duration.ofMinutes(11));
    callJson(mom, put("/api/v1/me/status"), "{\"options\":[\"RESTING\"],\"duration\":\"TODAY\"}")
        .andExpect(status().isOk());
    advance(Duration.ofSeconds(1));
    pushDispatcher.dispatch();
    assertThat(sentTo("fcm-status-merge")).isEqualTo(2);
  }
}
