package com.osondoson.server.global.security;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.servlet.util.matcher.PathPatternRequestMatcher;
import org.springframework.security.web.util.matcher.OrRequestMatcher;
import org.springframework.security.web.util.matcher.RequestMatcher;

/**
 * 보안 필터 체인 설정.
 * 세션과 CSRF를 끄고 모든 요청을 Bearer 액세스 토큰(우리 서버가 발급한 HS256 JWT)으로만 인증한다. 앱 전용 API라 쿠키를 쓰지 않기 때문이다.
 * 권한(가족 구성원인지, 만든 사람인지)은 여기서 보지 않고 각 서비스가 FamilyAccess로 확인한다. URL 규칙으로는
 * "이 가족의 구성원인가"를 표현할 수 없어서다.
 */
@Configuration
public class SecurityConfig {

  /**
   * 필터 체인. 공개 경로 외에는 인증이 필요하고, 401과 403은 ProblemDetail 처리기로 보낸다.
   * oauth2ResourceServer와 exceptionHandling 양쪽에 같은 처리기를 넣는 이유: 토큰이 잘못된 경우는 전자, 토큰이 아예 없는 경우는 후자를 거친다.
   */
  @Bean
  public SecurityFilterChain securityFilterChain(
      HttpSecurity http,
      JwtDecoder jwtDecoder,
      ProblemDetailAuthenticationEntryPoint authenticationEntryPoint,
      ProblemDetailAccessDeniedHandler accessDeniedHandler) throws Exception {
    RequestMatcher publicPaths = publicPaths();

    http
        .csrf(AbstractHttpConfigurer::disable)
        .formLogin(AbstractHttpConfigurer::disable)
        .httpBasic(AbstractHttpConfigurer::disable)
        .logout(AbstractHttpConfigurer::disable)
        .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
        .authorizeHttpRequests(authorize -> authorize
            .requestMatchers(publicPaths).permitAll()
            .anyRequest().authenticated())
        .oauth2ResourceServer(resourceServer -> resourceServer
            .jwt(jwt -> jwt.decoder(jwtDecoder))
            .bearerTokenResolver(new PublicPathIgnoringBearerTokenResolver(publicPaths))
            .authenticationEntryPoint(authenticationEntryPoint)
            .accessDeniedHandler(accessDeniedHandler))
        .exceptionHandling(exceptionHandling -> exceptionHandling
            .authenticationEntryPoint(authenticationEntryPoint)
            .accessDeniedHandler(accessDeniedHandler));
    return http.build();
  }

  /**
   * 토큰 없이 부를 수 있는 경로.
   * 로그인과 리프레시, 약관 본문(가입 전 동의 화면에서 보여 준다), 앱 버전 확인(로그인 전 업데이트 필요 화면을 띄운다),
   * 초대 링크 안내 페이지와 App Links 확인 파일(앱이 없는 사람과 안드로이드가 토큰 없이 연다), 에러 페이지.
   * 새 공개 경로를 추가할 때는 SecurityErrorResponseTest에도 같이 넣는다.
   */
  private RequestMatcher publicPaths() {
    PathPatternRequestMatcher.Builder path = PathPatternRequestMatcher.withDefaults();
    return new OrRequestMatcher(
        path.matcher(HttpMethod.POST, "/api/v1/auth/login/*"),
        path.matcher(HttpMethod.POST, "/api/v1/auth/refresh"),
        path.matcher(HttpMethod.GET, "/api/v1/legal/*"),
        path.matcher(HttpMethod.GET, "/api/v1/app/version"),
        path.matcher(HttpMethod.GET, "/i/*"),
        path.matcher(HttpMethod.GET, "/.well-known/assetlinks.json"),
        path.matcher("/error"));
  }
}
