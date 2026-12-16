package com.osondoson.server.domain.notification.push;

import java.util.Map;

/** 기기 하나에 푸시 하나를 보낸다. */
public interface PushSender {

  /** 결과에 따라 PushDispatcher가 줄 상태를 정한다. 예외를 던지지 않고 결과로 돌려준다(기기 하나의 실패가 다른 기기 보내기를 막지 않게). */
  Result send(String token, PushMessage message);

  enum Result {
    SENT,
    /** 앱을 지웠거나 토큰이 바뀌었다. 토큰을 지운다. */
    INVALID_TOKEN,
    /** 잠깐의 실패. 다음에 다시 보낸다. */
    RETRY
  }

  /** data는 앱이 눌렀을 때 열 화면을 고르는 데 쓴다(kind, familyId, targetId, notificationId). */
  record PushMessage(String title, String body, Map<String, String> data) {
  }
}
