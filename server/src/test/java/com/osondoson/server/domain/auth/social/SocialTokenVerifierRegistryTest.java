package com.osondoson.server.domain.auth.social;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.osondoson.server.domain.auth.AuthErrorCode;
import com.osondoson.server.global.error.CustomException;
import com.osondoson.server.global.error.ErrorCode;
import java.util.HashMap;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.support.StaticListableBeanFactory;
import org.springframework.boot.context.properties.bind.Binder;
import org.springframework.boot.context.properties.source.MapConfigurationPropertySource;

class SocialTokenVerifierRegistryTest {

  @Test
  void providerWithoutAudienceIsUnsupported() {
    SocialTokenVerifierRegistry registry = createRegistry(propertiesWithKakaoOnly(), noFakeVerifier());

    assertErrorCode(() -> registry.verify(Provider.GOOGLE, "any-token", null), AuthErrorCode.PROVIDER_UNSUPPORTED);
    assertErrorCode(() -> registry.verify(Provider.APPLE, "any-token", null), AuthErrorCode.PROVIDER_UNSUPPORTED);
  }

  @Test
  void providerWithAudienceIsRegistered() {
    SocialTokenVerifierRegistry registry = createRegistry(propertiesWithKakaoOnly(), noFakeVerifier());

    // 형식이 깨진 토큰은 JWKS를 받으러 가기 전에 거절된다(네트워크 불필요).
    assertErrorCode(() -> registry.verify(Provider.KAKAO, "not-a-jwt", null), AuthErrorCode.SOCIAL_TOKEN_INVALID);
  }

  @Test
  void fakeVerifierAcceptsDevTokensOnlyWhenPresent() {
    SocialTokenVerifierRegistry registry = createRegistry(propertiesWithKakaoOnly(), fakeVerifier());

    SocialIdentity identity = registry.verify(Provider.GOOGLE, "dev:tester", null);

    assertThat(identity.provider()).isEqualTo(Provider.GOOGLE);
    assertThat(identity.subject()).isEqualTo("tester");
  }

  @Test
  void devTokenIsNotAcceptedWithoutFakeVerifier() {
    SocialTokenVerifierRegistry registry = createRegistry(propertiesWithKakaoOnly(), noFakeVerifier());

    assertErrorCode(() -> registry.verify(Provider.KAKAO, "dev:tester", null), AuthErrorCode.SOCIAL_TOKEN_INVALID);
  }

  /**
   * application.properties와 같은 키로 바인딩해서, 빈 환경변수와 공백 섞인 목록도 확인한다.
   */
  private SocialProperties propertiesWithKakaoOnly() {
    Map<String, String> source = new HashMap<>();
    source.put("auth.social.providers.google.jwks-uri", "https://www.googleapis.com/oauth2/v3/certs");
    source.put("auth.social.providers.google.issuers", "https://accounts.google.com");
    source.put("auth.social.providers.google.audiences", "");
    source.put("auth.social.providers.kakao.jwks-uri", "https://kauth.kakao.com/.well-known/jwks.json");
    source.put("auth.social.providers.kakao.issuers", "https://kauth.kakao.com");
    source.put("auth.social.providers.kakao.audiences", "kakao-app-key, ");
    Binder binder = new Binder(new MapConfigurationPropertySource(source));
    return binder.bind("auth.social", SocialProperties.class).get();
  }

  private SocialTokenVerifierRegistry createRegistry(
      SocialProperties properties, ObjectProvider<FakeSocialVerifier> fakeVerifierProvider) {
    return new SocialTokenVerifierRegistry(properties, fakeVerifierProvider);
  }

  private ObjectProvider<FakeSocialVerifier> noFakeVerifier() {
    return new StaticListableBeanFactory().getBeanProvider(FakeSocialVerifier.class);
  }

  private ObjectProvider<FakeSocialVerifier> fakeVerifier() {
    StaticListableBeanFactory beanFactory = new StaticListableBeanFactory();
    beanFactory.addBean("fakeSocialVerifier", new FakeSocialVerifier());
    return beanFactory.getBeanProvider(FakeSocialVerifier.class);
  }

  private void assertErrorCode(Runnable action, ErrorCode expected) {
    assertThatThrownBy(action::run)
        .isInstanceOf(CustomException.class)
        .extracting(exception -> ((CustomException) exception).getErrorCode())
        .isEqualTo(expected);
  }
}
