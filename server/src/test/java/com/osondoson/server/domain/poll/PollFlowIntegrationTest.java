package com.osondoson.server.domain.poll;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.osondoson.server.support.FamilyIntegrationTestSupport;
import com.osondoson.server.support.MutableClock;
import java.time.Duration;
import java.time.Instant;
import org.junit.jupiter.api.Test;

class PollFlowIntegrationTest extends FamilyIntegrationTestSupport {

  @Test
  void voteChangeVoteAddOptionNudgeAndClose() throws Exception {
    TestFamily family = familyOf("poll-flow", "엄마", "아빠", "나");
    User mom = family.members()[0];
    User dad = family.members()[1];
    User me = family.members()[2];
    String base = "/api/v1/families/" + family.id() + "/polls";

    var created = callJson(mom, post(base),
            "{\"question\":\"추석에 뭐 먹을까?\",\"options\":[\"갈비찜\",\"잡채\"],"
                + "\"multiple\":false,\"allowAdd\":true}")
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.closed").value(false))
        .andExpect(jsonPath("$.deadline").doesNotExist())
        .andExpect(jsonPath("$.memberIds.length()").value(3))
        .andExpect(jsonPath("$.options[0].addedById").doesNotExist());
    String pollId = read(created, "$.id");
    String galbi = read(created, "$.options[0].id");
    String japchae = read(created, "$.options[1].id");
    String pollUrl = base + "/" + pollId;

    callJson(dad, put(pollUrl + "/votes"), "{\"optionIds\":[\"" + galbi + "\",\"" + japchae + "\"]}")
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("POLL_SINGLE_CHOICE"));
    callJson(dad, put(pollUrl + "/votes"), "{\"optionIds\":[\"" + galbi + "\"]}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.myOptionIds[0]").value(galbi));
    // 하나만 고르기에서 다른 걸 고르면 표가 옮겨 간다.
    callJson(dad, put(pollUrl + "/votes"), "{\"optionIds\":[\"" + japchae + "\"]}")
        .andExpect(jsonPath("$.options[0].voterIds.length()").value(0))
        .andExpect(jsonPath("$.options[1].voterIds[0]").value(dad.id().toString()));

    String bulgogi = read(callJson(me, post(pollUrl + "/options"), "{\"label\":\"불고기\"}")
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.options[2].addedById").value(me.id().toString())), "$.options[2].id");
    callJson(me, post(pollUrl + "/options"), "{\"label\":\" 불고기 \"}")
        .andExpect(status().isConflict())
        .andExpect(jsonPath("$.code").value("POLL_OPTION_DUPLICATE"));
    callJson(me, put(pollUrl + "/votes"), "{\"optionIds\":[\"" + bulgogi + "\"]}")
        .andExpect(status().isOk());

    // 엄마가 알리면 아직 안 한 사람은 엄마 자신뿐이라 아무도 받지 않는다. 아빠가 알리면 엄마가 받는다.
    call(mom, post(pollUrl + "/nudge"))
        .andExpect(jsonPath("$.nudgedUserIds.length()").value(0));
    call(dad, post(pollUrl + "/nudge"))
        .andExpect(jsonPath("$.nudgedUserIds[0]").value(mom.id().toString()));
    call(me, post(pollUrl + "/nudge"))
        .andExpect(jsonPath("$.nudgedUserIds.length()").value(0));

    call(dad, post(pollUrl + "/close"))
        .andExpect(status().isForbidden())
        .andExpect(jsonPath("$.code").value("NOT_POLL_CREATOR"));
    call(mom, post(pollUrl + "/close"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.closed").value(true));
    call(mom, post(pollUrl + "/close")).andExpect(status().isOk());
    callJson(mom, put(pollUrl + "/votes"), "{\"optionIds\":[\"" + galbi + "\"]}")
        .andExpect(status().isConflict())
        .andExpect(jsonPath("$.code").value("POLL_CLOSED"));

    callJson(mom, post(base), "{\"question\":\"새 투표\",\"options\":[\"가\",\"나\"],\"multiple\":true,\"allowAdd\":false}")
        .andExpect(status().isCreated());
    call(me, get(base))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.polls.length()").value(2))
        .andExpect(jsonPath("$.polls[0].question").value("새 투표"))
        .andExpect(jsonPath("$.polls[1].closed").value(true));
  }

  @Test
  void deadlinePassingClosesPoll() throws Exception {
    TestFamily family = familyOf("poll-deadline", "엄마", "아빠");
    User mom = family.members()[0];
    User dad = family.members()[1];
    String base = "/api/v1/families/" + family.id() + "/polls";
    Instant now = clock.instant();

    callJson(mom, post(base), "{\"question\":\"q\",\"options\":[\"가\",\"나\"],\"multiple\":true,"
            + "\"allowAdd\":false,\"deadline\":\"" + now.minusSeconds(1) + "\"}")
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("POLL_DEADLINE_INVALID"));
    callJson(mom, post(base), "{\"question\":\"q\",\"options\":[\"가\",\" 가\"],\"multiple\":true,\"allowAdd\":false}")
        .andExpect(status().isConflict())
        .andExpect(jsonPath("$.code").value("POLL_OPTION_DUPLICATE"));

    var created = callJson(mom, post(base), "{\"question\":\"q\",\"options\":[\"가\",\"나\"],\"multiple\":true,"
            + "\"allowAdd\":false,\"deadline\":\"" + now.plus(Duration.ofMinutes(5)) + "\"}")
        .andExpect(status().isCreated());
    String pollUrl = base + "/" + read(created, "$.id");
    String a = read(created, "$.options[0].id");
    String b = read(created, "$.options[1].id");

    callJson(dad, put(pollUrl + "/votes"), "{\"optionIds\":[\"" + a + "\",\"" + b + "\"]}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.myOptionIds.length()").value(2));
    callJson(dad, post(pollUrl + "/options"), "{\"label\":\"다\"}")
        .andExpect(status().isForbidden())
        .andExpect(jsonPath("$.code").value("POLL_ADD_NOT_ALLOWED"));
    callJson(dad, put(pollUrl + "/votes"), "{\"optionIds\":[\"00000000-0000-0000-0000-000000000000\"]}")
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("POLL_OPTION_NOT_FOUND"));

    // 액세스 토큰이 15분이라 시간은 마감을 막 넘길 만큼만 보낸다.
    ((MutableClock) clock).advance(Duration.ofMinutes(6));
    call(dad, get(pollUrl))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.closed").value(true));
    callJson(dad, put(pollUrl + "/votes"), "{\"optionIds\":[]}")
        .andExpect(status().isConflict())
        .andExpect(jsonPath("$.code").value("POLL_CLOSED"));
  }
}
