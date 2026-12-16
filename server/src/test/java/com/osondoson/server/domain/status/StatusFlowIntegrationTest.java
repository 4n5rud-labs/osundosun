package com.osondoson.server.domain.status;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.osondoson.server.support.FamilyIntegrationTestSupport;
import com.osondoson.server.support.MutableClock;
import java.time.Duration;
import org.junit.jupiter.api.Test;

class StatusFlowIntegrationTest extends FamilyIntegrationTestSupport {

  @Test
  void shareStatusSendHeartAndExpire() throws Exception {
    TestFamily family = familyOf("status-flow", "엄마", "나");
    User mom = family.members()[0];
    User me = family.members()[1];
    String base = "/api/v1/families/" + family.id() + "/statuses";

    callJson(me, put("/api/v1/me/status"),
            "{\"options\":[\"WORKING\",\"TIRED\",\"CALL_OK\"],\"duration\":\"ONE_HOUR\",\"note\":\"점심 먹고 연락할게\"}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.options.length()").value(3))
        .andExpect(jsonPath("$.expiresAt").exists());

    // 엄마 화면에서는 엄마가 맨 앞이다.
    call(mom, get(base))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.statuses[0].me").value(true))
        .andExpect(jsonPath("$.statuses[0].options.length()").value(0))
        .andExpect(jsonPath("$.statuses[1].options[0]").value("WORKING"))
        .andExpect(jsonPath("$.statuses[1].note").value("점심 먹고 연락할게"));

    call(mom, post(base + "/" + me.id() + "/heart")).andExpect(status().isNoContent());
    callJson(mom, post(base + "/" + me.id() + "/reply"), "{\"text\":\"괜찮아요?\"}")
        .andExpect(status().isNoContent());
    call(mom, post(base + "/" + mom.id() + "/heart"))
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("STATUS_TARGET_INVALID"));

    callJson(me, put("/api/v1/me/status"), "{\"options\":[\"WORKING\",\"EATING\"],\"duration\":\"TODAY\"}")
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("STATUS_GROUP_DUPLICATE"));
    callJson(me, put("/api/v1/me/status"), "{\"options\":[\"NOT_A_STATUS\"],\"duration\":\"TODAY\"}")
        .andExpect(status().isBadRequest());

    // 1시간이 지나면 빈 상태로 보인다. 토큰이 15분이라 다시 로그인한다.
    ((MutableClock) clock).advance(Duration.ofMinutes(61));
    User momAgain = login("status-flow-0");
    call(momAgain, get(base))
        .andExpect(jsonPath("$.statuses[1].options.length()").value(0))
        .andExpect(jsonPath("$.statuses[1].note").doesNotExist());
  }
}
