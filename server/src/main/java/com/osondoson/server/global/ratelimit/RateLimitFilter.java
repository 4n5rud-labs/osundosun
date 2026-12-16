package com.osondoson.server.global.ratelimit;

import com.github.benmanes.caffeine.cache.Cache;
import com.github.benmanes.caffeine.cache.Caffeine;
import com.osondoson.server.global.error.CommonErrorCode;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.List;
import java.util.concurrent.atomic.AtomicInteger;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.Order;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

/**
 * IP마다 1분에 받는 요청 수를 제한한다. 넘으면 429 TOO_MANY_REQUESTS와 Retry-After를 돌려준다.
 *
 * <p>왜 필요한가: 서버는 e2-micro 한 대라, 로그인(외부 JWKS로 ID 토큰 검증)이나 공개 초대 페이지(/i/)를 반복 호출만 해도 버티기 어렵다.
 * 초대 토큰은 128비트라 맞혀 들어오는 것은 불가능하지만, 요청 폭주는 막아야 한다.
 *
 * <p>어떻게: 1분 고정 창(fixed window) 카운터를 Caffeine 캐시에 둔다. 키는 "규칙 이름:IP"이고 1분 뒤 저절로 사라진다.
 * 토큰 버킷보다 거칠지만, 한 대 서버에서 폭주를 막는 목적에는 충분하고 코드가 짧다. 서버를 여러 대로 늘리면 Redis 같은 공유 저장소로 옮긴다.
 * IP는 request.getRemoteAddr()를 쓴다. 운영은 Caddy 뒤라 server.forward-headers-strategy로 실제 IP가 들어온다.
 *
 * <p>순서: Spring Security보다 먼저 돈다(HIGHEST_PRECEDENCE). 인증을 확인하는 비용조차 쓰기 전에 거르려는 것이다.
 * 통합 테스트는 같은 컨텍스트를 여러 테스트가 나눠 쓰고 모두 127.0.0.1에서 오므로 rate-limit.enabled=false로 끈다.
 * 한 집 와이파이(같은 IP)에서 가족 여럿이 같이 써도 걸리지 않게 한도는 넉넉히 잡았다.
 */
@Slf4j
@Component
@Order(Ordered.HIGHEST_PRECEDENCE + 10)
@ConditionalOnProperty(name = "rate-limit.enabled", havingValue = "true", matchIfMissing = true)
public class RateLimitFilter extends OncePerRequestFilter {

  /** 경로 앞부분과 1분 한도. 위에서부터 처음 맞는 규칙 하나만 쓴다. */
  private record Rule(String name, String method, String prefix, String contains, int perMinute) {

    boolean matches(HttpServletRequest request) {
      String path = request.getRequestURI();
      if (method != null && !method.equalsIgnoreCase(request.getMethod())) {
        return false;
      }
      if (!path.startsWith(prefix)) {
        return false;
      }
      return contains == null || path.contains(contains);
    }
  }

  private static final List<Rule> RULES = List.of(
      new Rule("login", null, "/api/v1/auth/login", null, 20),
      new Rule("refresh", null, "/api/v1/auth/refresh", null, 60),
      new Rule("invite-page", null, "/i/", null, 60),
      new Rule("well-known", null, "/.well-known/", null, 60),
      // 사진 30장 올리기는 주소 받기 30번이다. 실패 뒤 다시 올리기까지 넉넉히.
      new Rule("upload", "POST", "/api/v1/families/", "/media/uploads", 300),
      // 그 밖의 모든 API. 화면 하나가 요청 몇 개를 보내므로 넉넉히.
      new Rule("api", null, "/api/", null, 1200));

  private static final Duration WINDOW = Duration.ofMinutes(1);

  private final Cache<String, AtomicInteger> counters = Caffeine.newBuilder()
      .expireAfterWrite(WINDOW)
      .maximumSize(100_000)
      .build();

  @Override
  protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
      throws ServletException, IOException {
    Rule rule = RULES.stream().filter(candidate -> candidate.matches(request)).findFirst().orElse(null);
    if (rule == null) {
      chain.doFilter(request, response);
      return;
    }
    String key = rule.name() + ":" + request.getRemoteAddr();
    int count = counters.get(key, ignored -> new AtomicInteger()).incrementAndGet();
    if (count > rule.perMinute()) {
      if (count == rule.perMinute() + 1) {
        log.warn("요청 수 제한에 걸렸습니다. rule={}, ip={}", rule.name(), request.getRemoteAddr());
      }
      reject(response);
      return;
    }
    chain.doFilter(request, response);
  }

  /** GlobalExceptionHandler와 같은 ProblemDetail 모양으로 429를 쓴다. 필터는 컨트롤러 밖이라 핸들러를 거치지 않으므로 직접 쓴다. */
  private static void reject(HttpServletResponse response) throws IOException {
    CommonErrorCode errorCode = CommonErrorCode.TOO_MANY_REQUESTS;
    response.setStatus(errorCode.status().value());
    response.setHeader(HttpHeaders.RETRY_AFTER, String.valueOf(WINDOW.toSeconds()));
    response.setContentType(MediaType.APPLICATION_PROBLEM_JSON_VALUE);
    response.setCharacterEncoding(StandardCharsets.UTF_8.name());
    response.getWriter().write("{\"type\":\"about:blank\",\"title\":\"Too Many Requests\",\"status\":429,"
        + "\"detail\":\"" + errorCode.message() + "\",\"code\":\"" + errorCode.name() + "\"}");
  }
}
