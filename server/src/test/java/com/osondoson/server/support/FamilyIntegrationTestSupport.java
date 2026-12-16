package com.osondoson.server.support;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.osondoson.server.TestcontainersConfiguration;
import java.time.Clock;
import java.time.Instant;
import java.util.UUID;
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
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.testcontainers.junit.jupiter.Testcontainers;

/**
 * 가족 콘텐츠 통합 테스트의 공통 준비. 스케줄러는 꺼 두고 테스트가 직접 부른다. 같은 설정이라 스프링 컨텍스트를 한 번만 띄운다.
 * 테스트마다 prefix를 다르게 줘서 사용자가 겹치지 않게 한다.
 */
@SpringBootTest(properties = {"scheduling.enabled=false", "rate-limit.enabled=false"})
@AutoConfigureMockMvc
@ActiveProfiles("local")
@Import({TestcontainersConfiguration.class, FamilyIntegrationTestSupport.ClockOverride.class})
@Testcontainers(disabledWithoutDocker = true)
public abstract class FamilyIntegrationTestSupport {

  @TestConfiguration(proxyBeanMethods = false)
  static class ClockOverride {

    @Bean
    @Primary
    MutableClock testClock() {
      return new MutableClock(Instant.now());
    }
  }

  @Autowired
  protected MockMvc mockMvc;

  @Autowired
  protected Clock clock;

  protected record User(UUID id, String accessToken) {
  }

  /** 가족 하나와 그 구성원들. members[0]이 만든 사람이다. */
  protected record TestFamily(String id, User[] members) {
  }

  protected TestFamily familyOf(String prefix, String... names) throws Exception {
    User[] members = new User[names.length];
    for (int i = 0; i < names.length; i++) {
      members[i] = signUp(prefix + "-" + i, names[i]);
    }
    String body = call(members[0], post("/api/v1/families")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"name\":\"우리 가족\"}"))
        .andExpect(status().isCreated())
        .andReturn().getResponse().getContentAsString();
    String familyId = JsonPath.read(body, "$.id");
    if (names.length > 1) {
      String inviteBody = call(members[0], post("/api/v1/families/" + familyId + "/invites"))
          .andExpect(status().isCreated())
          .andReturn().getResponse().getContentAsString();
      String token = JsonPath.read(inviteBody, "$.token");
      for (int i = 1; i < names.length; i++) {
        call(members[i], post("/api/v1/invites/" + token + "/accept")).andExpect(status().isOk());
      }
    }
    return new TestFamily(familyId, members);
  }

  protected User signUp(String subject, String name) throws Exception {
    User user = login(subject);
    call(user, patch("/api/v1/me")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"name\":\"" + name + "\"}"))
        .andExpect(status().isOk());
    return user;
  }

  protected User login(String subject) throws Exception {
    String body = mockMvc.perform(post("/api/v1/auth/login/google")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"idToken\":\"dev:content-" + subject + "\",\"deviceId\":\"device-1\"}"))
        .andExpect(status().isOk())
        .andReturn().getResponse().getContentAsString();
    String accessToken = JsonPath.read(body, "$.accessToken");
    String meBody = mockMvc.perform(get("/api/v1/me")
            .header(HttpHeaders.AUTHORIZATION, "Bearer " + accessToken))
        .andReturn().getResponse().getContentAsString();
    String id = JsonPath.read(meBody, "$.id");
    return new User(UUID.fromString(id), accessToken);
  }

  protected ResultActions call(User user, MockHttpServletRequestBuilder request) throws Exception {
    return mockMvc.perform(request.header(HttpHeaders.AUTHORIZATION, "Bearer " + user.accessToken()));
  }

  protected ResultActions callJson(User user, MockHttpServletRequestBuilder request, String json)
      throws Exception {
    return call(user, request.contentType(MediaType.APPLICATION_JSON).content(json));
  }

  protected static String read(ResultActions result, String path) throws Exception {
    return JsonPath.read(result.andReturn().getResponse().getContentAsString(), path);
  }
}
