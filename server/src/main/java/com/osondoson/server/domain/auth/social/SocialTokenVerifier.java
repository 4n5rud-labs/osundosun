package com.osondoson.server.domain.auth.social;

/**
 * 소셜 ID 토큰 검증기. 지금은 OidcSocialTokenVerifier 하나가 구글과 카카오를 모두 맡는다.
 * 인터페이스로 둔 이유: OIDC가 아닌 제공자(예: 네이버)를 붙일 때 구현만 추가하면 되게 하려는 것이다.
 */
public interface SocialTokenVerifier {

  Provider provider();

  /**
   * @param nonce 앱이 로그인 요청에 넣은 nonce. null이면 nonce 검사를 건너뛴다.
   */
  SocialIdentity verify(String idToken, String nonce);
}
