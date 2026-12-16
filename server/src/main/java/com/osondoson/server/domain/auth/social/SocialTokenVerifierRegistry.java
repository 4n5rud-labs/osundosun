package com.osondoson.server.domain.auth.social;

import com.osondoson.server.domain.auth.AuthErrorCode;
import com.osondoson.server.domain.auth.social.SocialProperties.OidcProviderProperties;
import com.osondoson.server.global.error.CustomException;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.stereotype.Component;

/**
 * 설정에 audience(클라이언트 ID)가 있는 제공자만 로그인에 쓸 수 있다.
 * 키가 하나도 없어도 서버는 뜨고, 해당 제공자 로그인만 PROVIDER_UNSUPPORTED가 된다.
 */
@Slf4j
@Component
public class SocialTokenVerifierRegistry {

  private final Map<Provider, SocialTokenVerifier> verifiers = new EnumMap<>(Provider.class);
  private final FakeSocialVerifier fakeSocialVerifier;

  public SocialTokenVerifierRegistry(
      SocialProperties socialProperties,
      ObjectProvider<FakeSocialVerifier> fakeSocialVerifierProvider) {
    this.fakeSocialVerifier = fakeSocialVerifierProvider.getIfAvailable();
    registerOidcVerifiers(socialProperties.providers());
  }

  /**
   * AuthService.login이 부른다. local 프로필이면 가짜 토큰을 먼저 보고, 아니면 제공자별 검증기로 넘긴다.
   * 설정되지 않은 제공자는 PROVIDER_UNSUPPORTED(400)를 돌려준다.
   */
  public SocialIdentity verify(Provider provider, String idToken, String nonce) {
    if (fakeSocialVerifier != null && fakeSocialVerifier.supports(idToken)) {
      return fakeSocialVerifier.verify(provider, idToken);
    }
    SocialTokenVerifier verifier = verifiers.get(provider);
    if (verifier == null) {
      throw new CustomException(AuthErrorCode.PROVIDER_UNSUPPORTED);
    }
    return verifier.verify(idToken, nonce);
  }

  /** 서버 시작 때 한 번 돈다. 클라이언트 ID가 없는 제공자는 등록하지 않고 로그만 남긴다. */
  private void registerOidcVerifiers(Map<Provider, OidcProviderProperties> providers) {
    for (Map.Entry<Provider, OidcProviderProperties> entry : providers.entrySet()) {
      Provider provider = entry.getKey();
      OidcProviderProperties properties = entry.getValue();
      List<String> audiences = removeBlankValues(properties.audiences());
      if (audiences.isEmpty()) {
        log.info("{} login is disabled: no audience (client id) configured", provider);
        continue;
      }
      List<String> issuers = removeBlankValues(properties.issuers());
      verifiers.put(provider, OidcSocialTokenVerifier.fromJwksUri(provider, properties.jwksUri(), issuers, audiences));
      log.info("{} login is enabled", provider);
    }
  }

  /**
   * 환경변수가 비어 있거나 "a, b"처럼 공백이 섞여 들어와도 안전하게 정리한다.
   */
  private static List<String> removeBlankValues(List<String> values) {
    if (values == null) {
      return List.of();
    }
    return values.stream()
        .filter(Objects::nonNull)
        .map(String::strip)
        .filter(value -> !value.isEmpty())
        .toList();
  }
}
