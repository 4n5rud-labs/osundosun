package com.osondoson.server.domain.app;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.osondoson.server.support.FamilyIntegrationTestSupport;
import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;

@TestPropertySource(properties = {"app.release.latest-version=1.3.0", "app.release.min-version=1.1.0"})
class AppDeviceIntegrationTest extends FamilyIntegrationTestSupport {

  @Test
  void versionCheckWithoutLogin() throws Exception {
    mockMvc.perform(get("/api/v1/app/version").param("current", "1.0.5"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.latestVersion").value("1.3.0"))
        .andExpect(jsonPath("$.updateAvailable").value(true))
        .andExpect(jsonPath("$.updateRequired").value(true));
    mockMvc.perform(get("/api/v1/app/version").param("current", "1.2.0"))
        .andExpect(jsonPath("$.updateAvailable").value(true))
        .andExpect(jsonPath("$.updateRequired").value(false));
    mockMvc.perform(get("/api/v1/app/version"))
        .andExpect(jsonPath("$.updateAvailable").value(false));
  }

  @Test
  void familyDevicesShowLatestReport() throws Exception {
    TestFamily family = familyOf("device-report", "엄마", "나", "아빠");
    User mom = family.members()[0];
    User me = family.members()[1];
    String report = "{\"deviceId\":\"%s\",\"platform\":\"ANDROID\",\"appVersion\":\"%s\","
        + "\"notificationsAllowed\":%s,\"stepsAllowed\":%s}";

    callJson(mom, put("/api/v1/me/device-report"), report.formatted("old-phone", "1.0.0", true, true))
        .andExpect(status().isNoContent());
    ((com.osondoson.server.support.MutableClock) clock).advance(java.time.Duration.ofMinutes(1));
    callJson(mom, put("/api/v1/me/device-report"), report.formatted("new-phone", "1.3.0", false, true))
        .andExpect(status().isNoContent());
    callJson(me, put("/api/v1/me/device-report"), report.formatted("phone", "1.2.0", true, false))
        .andExpect(status().isNoContent());
    callJson(me, put("/api/v1/me/device-report"), report.formatted("phone", "abc", true, false))
        .andExpect(status().isBadRequest());

    call(me, get("/api/v1/families/" + family.id() + "/devices"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.devices.length()").value(2))
        .andExpect(jsonPath("$.devices[?(@.userId == '" + mom.id() + "')].appVersion").value("1.3.0"))
        .andExpect(jsonPath("$.devices[?(@.userId == '" + mom.id() + "')].notificationsAllowed").value(false))
        .andExpect(jsonPath("$.devices[?(@.userId == '" + mom.id() + "')].updateNeeded").value(false))
        .andExpect(jsonPath("$.devices[?(@.userId == '" + me.id() + "')].updateNeeded").value(true))
        .andExpect(jsonPath("$.devices[?(@.userId == '" + me.id() + "')].stepsAllowed").value(false));
    User outsider = signUp("device-outsider", "남");
    call(outsider, get("/api/v1/families/" + family.id() + "/devices")).andExpect(status().isNotFound());
  }
}
