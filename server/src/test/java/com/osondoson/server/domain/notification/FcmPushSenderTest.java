package com.osondoson.server.domain.notification;

import static org.assertj.core.api.Assertions.assertThatCode;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.osondoson.server.domain.notification.push.FcmPushSender;
import com.osondoson.server.domain.notification.push.PushProperties;
import java.nio.charset.StandardCharsets;
import java.security.KeyPairGenerator;
import java.time.Clock;
import java.util.Base64;
import org.junit.jupiter.api.Test;

/** 서비스 계정 JSON 읽기만 본다. 실제 발송은 FCM 키가 있어야 해서 여기서는 하지 않는다. */
class FcmPushSenderTest {

  @Test
  void readsServiceAccountJson() throws Exception {
    KeyPairGenerator generator = KeyPairGenerator.getInstance("RSA");
    generator.initialize(2048);
    String key = Base64.getMimeEncoder(64, "\n".getBytes(StandardCharsets.UTF_8))
        .encodeToString(generator.generateKeyPair().getPrivate().getEncoded());
    String pem = "-----BEGIN PRIVATE KEY-----\\n" + key.replace("\n", "\\n") + "\\n-----END PRIVATE KEY-----\\n";
    String json = "{\"type\":\"service_account\",\"project_id\":\"osondoson-test\","
        + "\"client_email\":\"push@osondoson-test.iam.gserviceaccount.com\",\"private_key\":\"" + pem + "\","
        + "\"token_uri\":\"https://oauth2.googleapis.com/token\"}";
    String encoded = Base64.getEncoder().encodeToString(json.getBytes(StandardCharsets.UTF_8));

    assertThatCode(() -> new FcmPushSender(new PushProperties("fcm", encoded), Clock.systemUTC()))
        .doesNotThrowAnyException();
  }

  @Test
  void failsFastWithoutKey() {
    assertThatThrownBy(() -> new FcmPushSender(new PushProperties("fcm", ""), Clock.systemUTC()))
        .isInstanceOf(IllegalStateException.class)
        .hasMessageContaining("FCM_SERVICE_ACCOUNT_BASE64");
  }
}
