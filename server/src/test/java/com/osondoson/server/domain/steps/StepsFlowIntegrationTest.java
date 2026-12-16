package com.osondoson.server.domain.steps;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.osondoson.server.support.FamilyIntegrationTestSupport;
import java.time.LocalDate;
import java.time.ZoneId;
import org.junit.jupiter.api.Test;

class StepsFlowIntegrationTest extends FamilyIntegrationTestSupport {

  @Test
  void familyTotalShareToggleAndWeek() throws Exception {
    TestFamily family = familyOf("steps-flow", "엄마", "아빠");
    User mom = family.members()[0];
    User dad = family.members()[1];
    String base = "/api/v1/families/" + family.id() + "/steps";
    LocalDate today = LocalDate.ofInstant(clock.instant(), ZoneId.of("Asia/Seoul"));

    callJson(mom, put("/api/v1/me/steps"), "{\"days\":[{\"day\":\"" + today + "\",\"steps\":8000}]}")
        .andExpect(status().isNoContent());
    // 같은 날은 덮어쓴다.
    callJson(mom, put("/api/v1/me/steps"), "{\"days\":[{\"day\":\"" + today + "\",\"steps\":8240}]}")
        .andExpect(status().isNoContent());
    callJson(dad, put("/api/v1/me/steps"), "{\"days\":[{\"day\":\"" + today + "\",\"steps\":11520}]}")
        .andExpect(status().isNoContent());
    callJson(dad, put("/api/v1/me/steps"), "{\"days\":[{\"day\":\"" + today.minusDays(30) + "\",\"steps\":1}]}")
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("STEP_DAY_INVALID"));

    call(dad, get(base + "/today"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.goal").value(40000))
        .andExpect(jsonPath("$.total").value(19760))
        .andExpect(jsonPath("$.members.length()").value(2))
        .andExpect(jsonPath("$.journey.from").value("서울"));

    callJson(mom, put(base + "/settings"),
            "{\"goal\":15000,\"shareMine\":false,\"notifyGoal\":true,\"eveningSummary\":true}")
        .andExpect(status().isOk());
    call(dad, get(base + "/settings"))
        .andExpect(jsonPath("$.goal").value(15000))
        .andExpect(jsonPath("$.shareMine").value(true))
        .andExpect(jsonPath("$.eveningSummary").value(false));

    // 엄마가 나누기를 끄면 합계에서 빠진다.
    call(dad, get(base + "/today"))
        .andExpect(jsonPath("$.total").value(11520))
        .andExpect(jsonPath("$.members.length()").value(1));
    call(dad, get(base + "/week"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.days.length()").value(7))
        .andExpect(jsonPath("$.days[" + (today.getDayOfWeek().getValue() - 1) + "].reached").value(false));
  }
}
