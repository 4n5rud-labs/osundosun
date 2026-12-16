package com.osondoson.server.domain.poll;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.osondoson.server.support.FamilyIntegrationTestSupport;
import com.osondoson.server.support.MutableClock;
import java.time.Duration;
import org.junit.jupiter.api.Test;

class PollDecideIntegrationTest extends FamilyIntegrationTestSupport {

  @Test
  void creatorDecidesAndDeletes() throws Exception {
    TestFamily family = familyOf("poll-decide", "엄마", "나");
    User mom = family.members()[0];
    User me = family.members()[1];
    String base = "/api/v1/families/" + family.id() + "/polls";
    var created = callJson(mom, post(base),
            "{\"question\":\"주말에 어디 갈까?\",\"options\":[\"바다\",\"산\"],\"multiple\":false,\"allowAdd\":false}")
        .andExpect(status().isCreated());
    String pollId = read(created, "$.id");
    String sea = read(created, "$.options[0].id");
    String mountain = read(created, "$.options[1].id");
    created.andExpect(jsonPath("$.decidedOptionId").doesNotExist());

    callJson(me, post(base + "/" + pollId + "/decide"), "{\"optionId\":\"" + sea + "\"}")
        .andExpect(status().isForbidden())
        .andExpect(jsonPath("$.code").value("NOT_POLL_CREATOR"));
    callJson(mom, post(base + "/" + pollId + "/decide"), "{\"optionId\":\"" + java.util.UUID.randomUUID() + "\"}")
        .andExpect(status().isBadRequest());

    ((MutableClock) clock).advance(Duration.ofSeconds(1));
    callJson(mom, post(base + "/" + pollId + "/decide"), "{\"optionId\":\"" + sea + "\"}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.closed").value(true))
        .andExpect(jsonPath("$.decidedOptionId").value(sea));
    ((MutableClock) clock).advance(Duration.ofSeconds(1));
    call(me, get("/api/v1/me/notifications"))
        .andExpect(jsonPath("$.notifications[0].kind").value("POLL"))
        .andExpect(jsonPath("$.notifications[0].title").value("엄마가 투표 결과를 정했어요"))
        .andExpect(jsonPath("$.notifications[0].detail").value("주말에 어디 갈까?: 바다"));
    callJson(mom, post(base + "/" + pollId + "/decide"), "{\"optionId\":\"" + mountain + "\"}")
        .andExpect(jsonPath("$.decidedOptionId").value(mountain));

    call(me, delete(base + "/" + pollId)).andExpect(status().isForbidden());
    call(mom, delete(base + "/" + pollId)).andExpect(status().isNoContent());
    call(me, get(base + "/" + pollId)).andExpect(status().isNotFound());
    call(me, get(base)).andExpect(jsonPath("$.polls.length()").value(0));
  }
}
