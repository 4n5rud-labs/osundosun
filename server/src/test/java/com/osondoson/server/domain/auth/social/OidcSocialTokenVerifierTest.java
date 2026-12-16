package com.osondoson.server.domain.auth.social;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.nimbusds.jose.JOSEException;
import com.nimbusds.jose.JWSAlgorithm;
import com.nimbusds.jose.JWSHeader;
import com.nimbusds.jose.crypto.RSASSASigner;
import com.nimbusds.jwt.JWTClaimsSet;
import com.nimbusds.jwt.SignedJWT;
import com.osondoson.server.domain.auth.AuthErrorCode;
import com.osondoson.server.global.error.CustomException;
import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.security.NoSuchAlgorithmException;
import java.security.interfaces.RSAPublicKey;
import java.time.Instant;
import java.util.Date;
import java.util.List;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;

/**
 * 실제 Google/Kakao 키 없이, 로컬에서 만든 RSA 키로 서명한 ID 토큰으로 검증 로직을 확인한다.
 * JWKS 대신 공개 키를 디코더에 바로 넣지만, 검증 규칙(createValidator)은 운영과 같은 것을 쓴다.
 */
class OidcSocialTokenVerifierTest {

  private static final String ISSUER = "https://accounts.google.com";
  private static final String CLIENT_ID = "test-client-id";

  private KeyPair providerKeyPair;
  private OidcSocialTokenVerifier verifier;

  @BeforeEach
  void setUp() throws NoSuchAlgorithmException {
    providerKeyPair = generateRsaKeyPair();
    NimbusJwtDecoder jwtDecoder =
        NimbusJwtDecoder.withPublicKey((RSAPublicKey) providerKeyPair.getPublic()).build();
    jwtDecoder.setJwtValidator(OidcSocialTokenVerifier.createValidator(
        List.of(ISSUER, "accounts.google.com"), List.of(CLIENT_ID)));
    verifier = new OidcSocialTokenVerifier(Provider.GOOGLE, jwtDecoder);
  }

  @Test
  void validTokenReturnsSubjectAndEmail() throws Exception {
    String idToken = sign(providerKeyPair, validClaims().build());

    SocialIdentity identity = verifier.verify(idToken, "nonce-1");

    assertThat(identity.provider()).isEqualTo(Provider.GOOGLE);
    assertThat(identity.subject()).isEqualTo("google-user-1");
    assertThat(identity.email()).isEqualTo("user@example.com");
  }

  @Test
  void nonceIsSkippedWhenRequestHasNoNonce() throws Exception {
    String idToken = sign(providerKeyPair, validClaims().build());

    SocialIdentity identity = verifier.verify(idToken, null);

    assertThat(identity.subject()).isEqualTo("google-user-1");
  }

  @Test
  void issuerWithoutSchemeIsAccepted() throws Exception {
    String idToken = sign(providerKeyPair, validClaims().issuer("accounts.google.com").build());

    SocialIdentity identity = verifier.verify(idToken, "nonce-1");

    assertThat(identity.subject()).isEqualTo("google-user-1");
  }

  @Test
  void tokenSignedWithAnotherKeyIsRejected() throws Exception {
    KeyPair attackerKeyPair = generateRsaKeyPair();
    String idToken = sign(attackerKeyPair, validClaims().build());

    assertSocialTokenInvalid(idToken, "nonce-1");
  }

  @Test
  void tokenForAnotherAppIsRejected() throws Exception {
    String idToken = sign(providerKeyPair, validClaims().audience("another-app").build());

    assertSocialTokenInvalid(idToken, "nonce-1");
  }

  @Test
  void tokenFromAnotherIssuerIsRejected() throws Exception {
    String idToken = sign(providerKeyPair, validClaims().issuer("https://evil.example.com").build());

    assertSocialTokenInvalid(idToken, "nonce-1");
  }

  @Test
  void expiredTokenIsRejected() throws Exception {
    Instant twoHoursAgo = Instant.now().minusSeconds(7200);
    JWTClaimsSet claims = validClaims()
        .issueTime(Date.from(twoHoursAgo))
        .expirationTime(Date.from(twoHoursAgo.plusSeconds(3600)))
        .build();
    String idToken = sign(providerKeyPair, claims);

    assertSocialTokenInvalid(idToken, "nonce-1");
  }

  @Test
  void wrongNonceIsRejected() throws Exception {
    String idToken = sign(providerKeyPair, validClaims().build());

    assertSocialTokenInvalid(idToken, "another-nonce");
  }

  @Test
  void malformedTokenIsRejected() {
    assertSocialTokenInvalid("not-a-jwt", null);
  }

  private void assertSocialTokenInvalid(String idToken, String nonce) {
    assertThatThrownBy(() -> verifier.verify(idToken, nonce))
        .isInstanceOf(CustomException.class)
        .extracting(exception -> ((CustomException) exception).getErrorCode())
        .isEqualTo(AuthErrorCode.SOCIAL_TOKEN_INVALID);
  }

  private JWTClaimsSet.Builder validClaims() {
    Instant now = Instant.now();
    return new JWTClaimsSet.Builder()
        .issuer(ISSUER)
        .subject("google-user-1")
        .audience(CLIENT_ID)
        .issueTime(Date.from(now))
        .expirationTime(Date.from(now.plusSeconds(3600)))
        .claim("nonce", "nonce-1")
        .claim("email", "user@example.com");
  }

  private static String sign(KeyPair keyPair, JWTClaimsSet claims) throws JOSEException {
    JWSHeader header = new JWSHeader.Builder(JWSAlgorithm.RS256).keyID("test-key").build();
    SignedJWT signedJwt = new SignedJWT(header, claims);
    signedJwt.sign(new RSASSASigner(keyPair.getPrivate()));
    return signedJwt.serialize();
  }

  private static KeyPair generateRsaKeyPair() throws NoSuchAlgorithmException {
    KeyPairGenerator generator = KeyPairGenerator.getInstance("RSA");
    generator.initialize(2048);
    return generator.generateKeyPair();
  }
}
