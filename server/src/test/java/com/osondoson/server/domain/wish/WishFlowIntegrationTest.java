package com.osondoson.server.domain.wish;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.osondoson.server.support.FamilyIntegrationTestSupport;
import com.osondoson.server.support.MutableClock;
import java.time.Duration;
import org.junit.jupiter.api.Test;

class WishFlowIntegrationTest extends FamilyIntegrationTestSupport {

  @Test
  void addListCountUpdateAndDelete() throws Exception {
    TestFamily family = familyOf("wish-flow", "아빠", "나");
    User dad = family.members()[0];
    User me = family.members()[1];
    String base = "/api/v1/families/" + family.id() + "/wishes";

    String wishId = read(callJson(dad, post(base),
            "{\"title\":\"등산 스틱\",\"price\":89000,\"link\":\"https://example.com/stick\",\"note\":\"가벼운 걸로\"}")
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.ownerId").value(dad.id().toString()))
        .andExpect(jsonPath("$.mine").value(true)), "$.id");
    // 테스트 시계는 멈춰 있어서, 최근 올린 순서를 보려면 시간을 조금 보낸다.
    ((MutableClock) clock).advance(Duration.ofSeconds(1));
    callJson(dad, post(base), "{\"title\":\"목 베개\",\"link\":\"\"}")
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.link").doesNotExist());

    call(me, get(base + "/counts"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.members.length()").value(2))
        .andExpect(jsonPath("$.members[0].count").value(2))
        .andExpect(jsonPath("$.members[1].count").value(0));

    call(me, get(base).param("ownerId", dad.id().toString()))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.wishes.length()").value(2))
        .andExpect(jsonPath("$.wishes[1].title").value("등산 스틱"))
        .andExpect(jsonPath("$.wishes[1].mine").value(false));

    // 남의 것은 고치거나 지울 수 없다.
    callJson(me, put(base + "/" + wishId), "{\"title\":\"바꿈\"}")
        .andExpect(status().isForbidden())
        .andExpect(jsonPath("$.code").value("NOT_WISH_OWNER"));
    call(me, delete(base + "/" + wishId))
        .andExpect(status().isForbidden());

    callJson(dad, put(base + "/" + wishId), "{\"title\":\"카본 등산 스틱\",\"price\":99000}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.title").value("카본 등산 스틱"))
        .andExpect(jsonPath("$.note").doesNotExist());

    call(dad, delete(base + "/" + wishId)).andExpect(status().isNoContent());
    call(me, get(base + "/" + wishId))
        .andExpect(status().isNotFound())
        .andExpect(jsonPath("$.code").value("WISH_NOT_FOUND"));
  }

  @Test
  void rejectsBadInputAndOutsiders() throws Exception {
    TestFamily family = familyOf("wish-guard", "엄마");
    User mom = family.members()[0];
    User stranger = signUp("wish-guard-stranger", "남");
    String base = "/api/v1/families/" + family.id() + "/wishes";

    callJson(mom, post(base), "{\"title\":\"앞치마\",\"link\":\"javascript:alert(1)\"}")
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("INVALID_INPUT"));
    callJson(mom, post(base), "{\"title\":\"앞치마\",\"price\":-1}")
        .andExpect(status().isBadRequest());

    String wishId = read(callJson(mom, post(base), "{\"title\":\"앞치마\"}")
        .andExpect(status().isCreated()), "$.id");

    call(stranger, get(base + "/" + wishId))
        .andExpect(status().isNotFound())
        .andExpect(jsonPath("$.code").value("FAMILY_NOT_FOUND"));
  }
}
