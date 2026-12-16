package com.osondoson.server.domain.notification.push;

import java.util.ArrayList;
import java.util.List;
import lombok.extern.slf4j.Slf4j;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;

/** 로컬 개발과 테스트용. 보내지 않고 로그를 남기고, 최근 100개를 기억한다(테스트에서 확인용). */
@Slf4j
@Component
@ConditionalOnProperty(name = "push.type", havingValue = "log")
public class LoggingPushSender implements PushSender {

  private static final int KEEP = 100;

  private final List<Sent> sent = new ArrayList<>();

  public record Sent(String token, PushMessage message) {
  }

  /** 보내지 않고 로그만 남긴 뒤 SENT로 친다. */
  @Override
  public synchronized Result send(String token, PushMessage message) {
    log.info("푸시(보내지 않음) token={} title={} body={} data={}",
        token, message.title(), message.body(), message.data());
    sent.add(new Sent(token, message));
    if (sent.size() > KEEP) {
      sent.removeFirst();
    }
    return Result.SENT;
  }

  /** 테스트에서 보낸 내용을 확인할 때 쓴다. */
  public synchronized List<Sent> sent() {
    return List.copyOf(sent);
  }
}
