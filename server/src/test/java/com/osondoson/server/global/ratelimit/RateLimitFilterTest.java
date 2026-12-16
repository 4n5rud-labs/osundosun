package com.osondoson.server.global.ratelimit;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockFilterChain;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;

/** 1분 한도를 넘으면 429와 code가 붙은 ProblemDetail을 돌려주고, IP와 규칙마다 따로 센다. */
class RateLimitFilterTest {

  private final RateLimitFilter filter = new RateLimitFilter();

  private int hit(String method, String path, String ip) throws Exception {
    MockHttpServletRequest request = new MockHttpServletRequest(method, path);
    request.setRemoteAddr(ip);
    MockHttpServletResponse response = new MockHttpServletResponse();
    filter.doFilter(request, response, new MockFilterChain());
    return response.getStatus();
  }

  @Test
  void loginIsLimitedPerIp() throws Exception {
    for (int i = 0; i < 20; i++) {
      assertThat(hit("POST", "/api/v1/auth/login/kakao", "1.1.1.1")).isEqualTo(200);
    }
    MockHttpServletRequest request = new MockHttpServletRequest("POST", "/api/v1/auth/login/kakao");
    request.setRemoteAddr("1.1.1.1");
    MockHttpServletResponse response = new MockHttpServletResponse();
    filter.doFilter(request, response, new MockFilterChain());

    assertThat(response.getStatus()).isEqualTo(429);
    assertThat(response.getHeader("Retry-After")).isEqualTo("60");
    assertThat(response.getContentAsString()).contains("\"code\":\"TOO_MANY_REQUESTS\"");
    // 다른 IP와 다른 규칙은 따로 센다.
    assertThat(hit("POST", "/api/v1/auth/login/kakao", "2.2.2.2")).isEqualTo(200);
    assertThat(hit("GET", "/api/v1/me", "1.1.1.1")).isEqualTo(200);
  }

  @Test
  void pathsOutsideRulesAreNotCounted() throws Exception {
    for (int i = 0; i < 2000; i++) {
      assertThat(hit("GET", "/actuator/health", "3.3.3.3")).isEqualTo(200);
    }
  }
}
