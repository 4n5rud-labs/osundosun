package com.osondoson.server.domain.user;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.osondoson.server.support.FamilyIntegrationTestSupport;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

class ProfileWithdrawalIntegrationTest extends FamilyIntegrationTestSupport {

  @Test
  void colorAndConsent() throws Exception {
    User me = signUp("profile-color", "나");
    call(me, get("/api/v1/me"))
        .andExpect(jsonPath("$.color").value("MINT"))
        .andExpect(jsonPath("$.consentRequired").value(true));

    callJson(me, patch("/api/v1/me"), "{\"color\":\"CORAL\"}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.name").value("나"))
        .andExpect(jsonPath("$.color").value("CORAL"));
    callJson(me, patch("/api/v1/me"), "{}").andExpect(status().isBadRequest());
    callJson(me, patch("/api/v1/me"), "{\"name\":\"  \"}").andExpect(status().isBadRequest());
    callJson(me, patch("/api/v1/me"), "{\"color\":\"PINK\"}").andExpect(status().isBadRequest());

    // 약관은 로그인 없이 읽는다.
    String version = read(mockMvc.perform(get("/api/v1/legal/terms"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.title").value("서비스 이용약관"))
        .andExpect(jsonPath("$.body").isNotEmpty()), "$.version");
    String privacy = read(mockMvc.perform(get("/api/v1/legal/privacy")).andExpect(status().isOk()), "$.version");
    mockMvc.perform(get("/api/v1/legal/marketing")).andExpect(status().isNotFound());

    callJson(me, post("/api/v1/me/consents"),
            "{\"termsVersion\":\"old\",\"privacyVersion\":\"" + privacy + "\",\"ageConfirmed\":true}")
        .andExpect(status().isConflict())
        .andExpect(jsonPath("$.code").value("VERSION_OUTDATED"));
    callJson(me, post("/api/v1/me/consents"),
            "{\"termsVersion\":\"" + version + "\",\"privacyVersion\":\"" + privacy + "\",\"ageConfirmed\":false}")
        .andExpect(status().isBadRequest());
    String ok = "{\"termsVersion\":\"" + version + "\",\"privacyVersion\":\"" + privacy + "\",\"ageConfirmed\":true}";
    callJson(me, post("/api/v1/me/consents"), ok).andExpect(status().isNoContent());
    callJson(me, post("/api/v1/me/consents"), ok).andExpect(status().isNoContent());
    call(me, get("/api/v1/me")).andExpect(jsonPath("$.consentRequired").value(false));
  }

  @Test
  void membersCarryColorAndInviteShowsWhoJoined() throws Exception {
    TestFamily family = familyOf("profile-invite", "엄마", "나");
    User mom = family.members()[0];
    User me = family.members()[1];
    callJson(me, patch("/api/v1/me"), "{\"color\":\"SKY\"}").andExpect(status().isOk());

    call(mom, get("/api/v1/families/" + family.id()))
        .andExpect(jsonPath("$.members[?(@.realName == '나')].color").value("SKY"))
        .andExpect(jsonPath("$.members[?(@.realName == '엄마')].color").value("MINT"));

    call(mom, get("/api/v1/families/" + family.id() + "/invites/current"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.token").isNotEmpty())
        .andExpect(jsonPath("$.joinedUserIds.length()").value(1))
        .andExpect(jsonPath("$.joinedUserIds[0]").value(me.id().toString()));
    call(mom, post("/api/v1/families/" + family.id() + "/invites")).andExpect(status().isCreated());
    call(me, get("/api/v1/families/" + family.id() + "/invites/current"))
        .andExpect(jsonPath("$.joinedUserIds.length()").value(0));
  }

  @Test
  void withdrawLeavesFamilyAndBlocksTokens() throws Exception {
    TestFamily family = familyOf("withdraw", "엄마", "나");
    User mom = family.members()[0];
    User me = family.members()[1];
    String base = "/api/v1/families/" + family.id();
    callJson(me, put(base + "/nicknames"),
            "{\"nicknames\":[{\"targetUserId\":\"" + mom.id() + "\",\"nickname\":\"엄마\"}]}")
        .andExpect(status().isOk());
    callJson(me, put("/api/v1/me/status"), "{\"options\":[\"RESTING\"],\"duration\":\"TODAY\"}")
        .andExpect(status().isOk());
    callJson(me, post(base + "/wishes"), "{\"title\":\"운동화\"}").andExpect(status().isCreated());
    callJson(me, post(base + "/memos"), "{\"category\":\"HOME\",\"title\":\"와이파이\",\"content\":\"1234\",\"locked\":false,\"audienceIds\":[]}")
        .andExpect(status().isCreated());

    // 만든 사람이 탈퇴하면 남은 사람이 넘겨받는다.
    call(mom, delete("/api/v1/me")).andExpect(status().isNoContent());
    call(mom, get("/api/v1/me"))
        .andExpect(status().isUnauthorized())
        .andExpect(jsonPath("$.code").value("TOKEN_INVALID"));
    call(me, get(base))
        .andExpect(jsonPath("$.members.length()").value(1))
        .andExpect(jsonPath("$.myRole").value("OWNER"));

    call(me, delete("/api/v1/me")).andExpect(status().isNoContent());
    // 같은 소셜 계정으로 다시 들어오면 새 사용자다. 예전 가족은 없다.
    User again = login("withdraw-1");
    call(again, get("/api/v1/me"))
        .andExpect(jsonPath("$.status").value("ONBOARDING"))
        .andExpect(jsonPath("$.id").value(org.hamcrest.Matchers.not(me.id().toString())));
    call(again, get("/api/v1/families")).andExpect(jsonPath("$.families.length()").value(0));
    mockMvc.perform(post("/api/v1/auth/refresh").contentType(MediaType.APPLICATION_JSON)
            .content("{\"refreshToken\":\"nope\"}"))
        .andExpect(status().isUnauthorized());
  }
}
