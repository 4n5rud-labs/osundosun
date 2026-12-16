package com.osondoson.server.domain.notification.push;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * type이 fcm이면 Firebase Cloud Messaging으로 보낸다. fcmServiceAccountBase64는
 * Firebase 콘솔에서 받은 서비스 계정 JSON 파일을 base64로 바꾼 한 줄이다.
 * type이 log면 보내지 않고 로그만 남긴다(로컬 개발과 테스트용).
 */
@ConfigurationProperties("push")
public record PushProperties(String type, String fcmServiceAccountBase64) {

  public PushProperties {
    if (type == null || type.isBlank()) {
      type = "fcm";
    }
  }
}
