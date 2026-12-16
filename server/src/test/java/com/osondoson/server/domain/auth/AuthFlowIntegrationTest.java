package com.osondoson.server.domain.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.osondoson.server.TestcontainersConfiguration;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.testcontainers.junit.jupiter.Testcontainers;

/**
 * local 프로필의 가짜 소셜 토큰(dev:...)으로 로그인부터 로그아웃까지 실제 DB에서 돌려 본다.
 * 같은 기기 재로그인 시 이전 세션이 끊기는지(부분 유니크 인덱스)도 여기서 확인한다. Docker가 없으면 건너뛴다.
 */
@SpringBootTest(properties = "rate-limit.enabled=false")
@AutoConfigureMockMvc
@ActiveProfiles("local")
@Import(TestcontainersConfiguration.class)
@Testcontainers(disabledWithoutDocker = true)
class AuthFlowIntegrationTest {

  @Autowired
  private MockMvc mockMvc;

  @Test
  void loginOnboardRefreshAndLogout() throws Exception {
    String loginBody = login("dev:flow-user", "device-1");
    String accessToken = JsonPath.read(loginBody, "$.accessToken");
    String refreshToken = JsonPath.read(loginBody, "$.refreshToken");

    mockMvc.perform(get("/api/v1/me").header(HttpHeaders.AUTHORIZATION, "Bearer " + accessToken))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.status").value("ONBOARDING"));

    mockMvc.perform(patch("/api/v1/me")
            .header(HttpHeaders.AUTHORIZATION, "Bearer " + accessToken)
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"name\":\"아빠\"}"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.status").value("ACTIVE"));

    String refreshBody = mockMvc.perform(post("/api/v1/auth/refresh")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"refreshToken\":\"" + refreshToken + "\"}"))
        .andExpect(status().isOk())
        .andReturn().getResponse().getContentAsString();
    String newRefreshToken = JsonPath.read(refreshBody, "$.refreshToken");

    mockMvc.perform(post("/api/v1/auth/logout")
            .header(HttpHeaders.AUTHORIZATION, "Bearer " + accessToken)
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"refreshToken\":\"" + newRefreshToken + "\"}"))
        .andExpect(status().isNoContent());

    mockMvc.perform(post("/api/v1/auth/refresh")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"refreshToken\":\"" + newRefreshToken + "\"}"))
        .andExpect(status().isUnauthorized())
        .andExpect(jsonPath("$.code").value("REFRESH_TOKEN_INVALID"));
  }

  @Test
  void secondLoginOnSameDeviceRevokesPreviousSession() throws Exception {
    String firstLogin = login("dev:same-device-user", "device-1");
    String firstRefreshToken = JsonPath.read(firstLogin, "$.refreshToken");

    String secondLogin = login("dev:same-device-user", "device-1");

    mockMvc.perform(post("/api/v1/auth/refresh")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"refreshToken\":\"" + firstRefreshToken + "\"}"))
        .andExpect(status().isUnauthorized())
        .andExpect(jsonPath("$.code").value("REFRESH_TOKEN_INVALID"));
    Boolean isNewUser = JsonPath.read(secondLogin, "$.isNewUser");
    assertThat(isNewUser).isFalse();
  }

  private String login(String idToken, String deviceId) throws Exception {
    return mockMvc.perform(post("/api/v1/auth/login/google")
            .contentType(MediaType.APPLICATION_JSON)
            .content("{\"idToken\":\"" + idToken + "\",\"deviceId\":\"" + deviceId + "\"}"))
        .andExpect(status().isOk())
        .andReturn().getResponse().getContentAsString();
  }
}
