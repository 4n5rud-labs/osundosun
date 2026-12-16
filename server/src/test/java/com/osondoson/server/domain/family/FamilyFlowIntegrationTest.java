package com.osondoson.server.domain.family;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.osondoson.server.TestcontainersConfiguration;
import com.osondoson.server.support.MutableClock;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Import;
import org.springframework.context.annotation.Primary;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.testcontainers.junit.jupiter.Testcontainers;

/**
 * 가족 만들기부터 초대, 호칭, 내보내기, 나가기까지 실제 DB에서 돌려 본다. Docker가 없으면 건너뛴다.
 * 테스트마다 사용자 이름(dev:...)을 다르게 써서 서로 영향을 주지 않게 했다.
 */
@SpringBootTest(properties = "rate-limit.enabled=false")
@AutoConfigureMockMvc
@ActiveProfiles("local")
@Import({TestcontainersConfiguration.class, FamilyFlowIntegrationTest.ClockOverride.class})
@Testcontainers(disabledWithoutDocker = true)
class FamilyFlowIntegrationTest {

  @TestConfiguration(proxyBeanMethods = false)
  static class ClockOverride {

    @Bean
    @Primary
    MutableClock testClock() {
      return new MutableClock(Instant.now());
    }
  }

  @Autowired
  private MockMvc mockMvc;

  @Autowired
  private Clock clock;

  @Autowired
  private org.springframework.jdbc.core.JdbcTemplate jdbcTemplate;

  @Test
  void createInviteJoinAndSetNicknames() throws Exception {
    User mom = signUp("create-mom", "박순자");
    User me = signUp("create-me", "김민준");

    String familyId = createFamily(mom, "우리 가족");
    String token = issueInvite(mom, familyId);

    call(me, get("/api/v1/invites/" + token))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.familyName").value("우리 가족"))
        .andExpect(jsonPath("$.memberCount").value(1));

    call(me, post("/api/v1/invites/" + token + "/accept"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.myRole").value("MEMBER"))
        .andExpect(jsonPath("$.members.length()").value(2));

    call(me, put("/api/v1/families/" + familyId + "/nicknames")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"nicknames\":[{\"targetUserId\":\"" + mom.id() + "\",\"nickname\":\"엄마\"}]}"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.members[0].nickname").value("엄마"))
        .andExpect(jsonPath("$.members[0].realName").value("박순자"));

    // 호칭은 정한 사람에게만 보인다.
    call(mom, get("/api/v1/families/" + familyId))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.members[0].nickname").doesNotExist())
        .andExpect(jsonPath("$.members[0].me").value(true));

    call(me, get("/api/v1/families"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.families[0].memberCount").value(2));

    call(me, post("/api/v1/invites/" + token + "/accept"))
        .andExpect(status().isConflict())
        .andExpect(jsonPath("$.code").value("ALREADY_FAMILY_MEMBER"));
  }

  @Test
  void outsiderCannotSeeFamily() throws Exception {
    User owner = signUp("outsider-owner", "아빠");
    User stranger = signUp("outsider-stranger", "남");
    String familyId = createFamily(owner, "김씨네");

    call(stranger, get("/api/v1/families/" + familyId))
        .andExpect(status().isNotFound())
        .andExpect(jsonPath("$.code").value("FAMILY_NOT_FOUND"));
  }

  @Test
  void userWithoutNameCannotCreateFamily() throws Exception {
    User noName = login("no-name");

    call(noName, post("/api/v1/families")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"name\":\"우리 가족\"}"))
        .andExpect(status().isConflict())
        .andExpect(jsonPath("$.code").value("PROFILE_REQUIRED"));
  }

  @Test
  void newLinkRevokesOldOneAndLinksExpireAfterADay() throws Exception {
    User owner = signUp("expire-owner", "엄마");
    User joiner = signUp("expire-joiner", "동생");
    String familyId = createFamily(owner, "본가");

    String oldToken = issueInvite(owner, familyId);
    String newToken = issueInvite(owner, familyId);
    assertThat(newToken).isNotEqualTo(oldToken).matches("^[A-Za-z0-9_-]{22}$");

    call(joiner, get("/api/v1/invites/" + oldToken))
        .andExpect(status().isNotFound())
        .andExpect(jsonPath("$.code").value("INVITE_LINK_INVALID"));

    // 23시간 뒤에는 아직 쓸 수 있고, 24시간이 지나면 만료다. 액세스 토큰은 15분이라 시각을 옮긴 뒤 다시 로그인한다.
    ((MutableClock) clock).advance(Duration.ofHours(23));
    try {
      User nextDay = signUp("expire-joiner-day", "동생");
      call(nextDay, get("/api/v1/invites/" + newToken)).andExpect(status().isOk());
      ((MutableClock) clock).advance(Duration.ofHours(2));
      User tooLate = signUp("expire-joiner-late", "동생");
      call(tooLate, get("/api/v1/invites/" + newToken))
          .andExpect(status().isGone())
          .andExpect(jsonPath("$.code").value("INVITE_EXPIRED"));
    } finally {
      ((MutableClock) clock).advance(Duration.ofHours(-25));
    }
  }

  @Test
  void inviteResponseCarriesShareableUrl() throws Exception {
    User owner = signUp("url-owner", "엄마");
    String familyId = createFamily(owner, "본가");

    String body = call(owner, post("/api/v1/families/" + familyId + "/invites"))
        .andExpect(status().isCreated())
        .andReturn().getResponse().getContentAsString();
    String token = JsonPath.read(body, "$.token");
    assertThat((String) JsonPath.read(body, "$.url")).isEqualTo("https://osondoson.togetherbros.uk/i/" + token);

    call(owner, get("/api/v1/families/" + familyId + "/invites/current"))
        .andExpect(jsonPath("$.token").value(token))
        .andExpect(jsonPath("$.url").value("https://osondoson.togetherbros.uk/i/" + token));
  }

  @Test
  void malformedOrUnknownLinksAreInvalid() throws Exception {
    User guesser = signUp("link-guesser", "누구");

    call(guesser, get("/api/v1/invites/123456"))
        .andExpect(status().isNotFound())
        .andExpect(jsonPath("$.code").value("INVITE_LINK_INVALID"));
    call(guesser, get("/api/v1/invites/AAAAAAAAAAAAAAAAAAAAAA"))
        .andExpect(status().isNotFound())
        .andExpect(jsonPath("$.code").value("INVITE_LINK_INVALID"));
    call(guesser, post("/api/v1/invites/AAAAAAAAAAAAAAAAAAAAAA/accept"))
        .andExpect(status().isNotFound());
  }

  @Test
  void landingPageAndAssetLinksArePublic() throws Exception {
    User owner = signUp("landing-owner", "엄마");
    String familyId = createFamily(owner, "비밀 가족");
    String token = issueInvite(owner, familyId);

    String html = mockMvc.perform(get("/i/" + token))
        .andExpect(status().isOk())
        .andReturn().getResponse().getContentAsString();
    // 로그인 없이 보는 페이지라 가족 이름은 드러나지 않고, 앱으로 넘기는 intent 주소만 있다.
    assertThat(html)
        .contains("가족 초대가 왔어요")
        .contains("intent://osondoson.togetherbros.uk/i/" + token + "#Intent;scheme=https;package=com.osondoson.app;")
        .doesNotContain("비밀 가족");

    // 모양이 틀린 토큰은 페이지에 넣지 않는다.
    String broken = mockMvc.perform(get("/i/<script>"))
        .andExpect(status().isOk())
        .andReturn().getResponse().getContentAsString();
    assertThat(broken).doesNotContain("<script>").doesNotContain("intent://");

    mockMvc.perform(get("/.well-known/assetlinks.json"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.length()").value(0));
  }

  @Test
  void onlyOwnerRemovesAndRemovedMemberCanRejoin() throws Exception {
    User owner = signUp("remove-owner", "엄마");
    User dad = signUp("remove-dad", "아빠");
    User sister = signUp("remove-sister", "동생");
    String familyId = createFamily(owner, "우리 가족");
    join(dad, issueInvite(owner, familyId));
    join(sister, issueInvite(owner, familyId));

    call(dad, delete("/api/v1/families/" + familyId + "/members/" + sister.id()))
        .andExpect(status().isForbidden())
        .andExpect(jsonPath("$.code").value("NOT_FAMILY_OWNER"));

    call(owner, delete("/api/v1/families/" + familyId + "/members/" + sister.id()))
        .andExpect(status().isNoContent());
    call(sister, get("/api/v1/families/" + familyId)).andExpect(status().isNotFound());

    join(sister, issueInvite(owner, familyId));
    call(sister, get("/api/v1/families/" + familyId))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.myRole").value("MEMBER"));
  }

  @Test
  void removingMemberRevokesLinksSoTheyCannotComeBackWithTheOldOne() throws Exception {
    User owner = signUp("kick-owner", "엄마");
    User son = signUp("kick-son", "아들");
    String familyId = createFamily(owner, "우리 가족");
    String link = issueInvite(owner, familyId);
    join(son, link);

    call(owner, delete("/api/v1/families/" + familyId + "/members/" + son.id()))
        .andExpect(status().isNoContent());

    // 24시간이 안 지났어도 내보낼 때 링크가 무효가 됐다.
    call(son, post("/api/v1/invites/" + link + "/accept"))
        .andExpect(status().isNotFound())
        .andExpect(jsonPath("$.code").value("INVITE_LINK_INVALID"));
    call(son, get("/api/v1/families/" + familyId)).andExpect(status().isNotFound());
  }

  @Test
  void joiningTwiceIsAlreadyMemberNotServerError() throws Exception {
    User owner = signUp("twice-owner", "엄마");
    User dad = signUp("twice-dad", "아빠");
    String familyId = createFamily(owner, "우리 가족");
    String link = issueInvite(owner, familyId);
    join(dad, link);

    call(dad, post("/api/v1/invites/" + link + "/accept"))
        .andExpect(status().isConflict())
        .andExpect(jsonPath("$.code").value("ALREADY_FAMILY_MEMBER"));
  }

  @Test
  void lastTwoLeavingAtOnceStillDeletesFamily() throws Exception {
    User owner = signUp("race-owner", "엄마");
    User dad = signUp("race-dad", "아빠");
    String familyId = createFamily(owner, "우리 가족");
    join(dad, issueInvite(owner, familyId));

    // 두 사람이 동시에 나간다. 가족 줄 잠금이 없으면 서로를 남은 사람으로 보고 가족이 지워지지 않았다.
    java.util.concurrent.CountDownLatch start = new java.util.concurrent.CountDownLatch(1);
    try (var executor = java.util.concurrent.Executors.newFixedThreadPool(2)) {
      var first = executor.submit(() -> {
        start.await();
        return call(owner, post("/api/v1/families/" + familyId + "/leave")).andReturn().getResponse().getStatus();
      });
      var second = executor.submit(() -> {
        start.await();
        return call(dad, post("/api/v1/families/" + familyId + "/leave")).andReturn().getResponse().getStatus();
      });
      start.countDown();
      org.assertj.core.api.Assertions.assertThat(first.get()).isEqualTo(204);
      org.assertj.core.api.Assertions.assertThat(second.get()).isEqualTo(204);
    }
    Integer alive = jdbcTemplate.queryForObject(
        "select count(*) from family where id = ?::uuid and deleted_at is null", Integer.class, familyId);
    org.assertj.core.api.Assertions.assertThat(alive).isZero();
  }

  @Test
  void ownerLeavingHandsOverAndLastLeaveDeletesFamily() throws Exception {
    User owner = signUp("leave-owner", "엄마");
    User dad = signUp("leave-dad", "아빠");
    String familyId = createFamily(owner, "우리 가족");
    join(dad, issueInvite(owner, familyId));

    call(owner, post("/api/v1/families/" + familyId + "/leave")).andExpect(status().isNoContent());
    call(dad, get("/api/v1/families/" + familyId))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.myRole").value("OWNER"))
        .andExpect(jsonPath("$.members.length()").value(1));

    call(dad, post("/api/v1/families/" + familyId + "/leave")).andExpect(status().isNoContent());
    call(dad, get("/api/v1/families"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.families.length()").value(0));
  }

  @Test
  void anyMemberCanRename() throws Exception {
    User owner = signUp("rename-owner", "엄마");
    User dad = signUp("rename-dad", "아빠");
    String familyId = createFamily(owner, "우리 가족");
    join(dad, issueInvite(owner, familyId));

    call(dad, patch("/api/v1/families/" + familyId)
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"name\":\"서울숲 집\"}"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.name").value("서울숲 집"));
  }

  @Test
  void cannotNicknameSelfOrOutsider() throws Exception {
    User owner = signUp("nick-owner", "엄마");
    User stranger = signUp("nick-stranger", "남");
    String familyId = createFamily(owner, "우리 가족");

    for (UUID target : List.of(owner.id(), stranger.id())) {
      call(owner, put("/api/v1/families/" + familyId + "/nicknames")
              .contentType(MediaType.APPLICATION_JSON)
              .content("{\"nicknames\":[{\"targetUserId\":\"" + target + "\",\"nickname\":\"누구\"}]}"))
          .andExpect(status().isBadRequest())
          .andExpect(jsonPath("$.code").value("NICKNAME_TARGET_INVALID"));
    }
  }

  private record User(UUID id, String accessToken) {
  }

  private User login(String subject) throws Exception {
    String body = mockMvc.perform(post("/api/v1/auth/login/google")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"idToken\":\"dev:family-" + subject + "\",\"deviceId\":\"device-1\"}"))
        .andExpect(status().isOk())
        .andReturn().getResponse().getContentAsString();
    String accessToken = JsonPath.read(body, "$.accessToken");
    String meBody = mockMvc.perform(get("/api/v1/me")
            .header(HttpHeaders.AUTHORIZATION, "Bearer " + accessToken))
        .andReturn().getResponse().getContentAsString();
    String id = JsonPath.read(meBody, "$.id");
    return new User(UUID.fromString(id), accessToken);
  }

  private User signUp(String subject, String name) throws Exception {
    User user = login(subject);
    call(user, patch("/api/v1/me")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"name\":\"" + name + "\"}"))
        .andExpect(status().isOk());
    return user;
  }

  private String createFamily(User owner, String name) throws Exception {
    String body = call(owner, post("/api/v1/families")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"name\":\"" + name + "\"}"))
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.myRole").value("OWNER"))
        .andReturn().getResponse().getContentAsString();
    return JsonPath.read(body, "$.id");
  }

  private String issueInvite(User user, String familyId) throws Exception {
    String body = call(user, post("/api/v1/families/" + familyId + "/invites"))
        .andExpect(status().isCreated())
        .andReturn().getResponse().getContentAsString();
    return JsonPath.read(body, "$.token");
  }

  private void join(User user, String token) throws Exception {
    call(user, post("/api/v1/invites/" + token + "/accept")).andExpect(status().isOk());
  }

  private ResultActions call(
      User user,
      org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder request)
      throws Exception {
    return mockMvc.perform(request.header(HttpHeaders.AUTHORIZATION, "Bearer " + user.accessToken()));
  }
}
