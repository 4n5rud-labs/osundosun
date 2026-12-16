package com.osondoson.server.domain.auth.social;

import java.util.List;
import java.util.Map;
import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * auth.social.providers.{google|kakao|apple}.* 설정.
 * 새 OIDC 제공자(예: Apple)는 이 아래에 설정 한 덩어리만 추가하면 된다.
 */
@ConfigurationProperties("auth.social")
public record SocialProperties(Map<Provider, OidcProviderProperties> providers) {

  public SocialProperties {
    if (providers == null) {
      providers = Map.of();
    }
  }

  public record OidcProviderProperties(
      String jwksUri,
      List<String> issuers,
      List<String> audiences
  ) {
  }
}
