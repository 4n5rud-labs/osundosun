package com.osondoson.server.domain.notification.push;

import com.osondoson.server.domain.notification.entity.DeviceToken;
import com.osondoson.server.domain.notification.entity.Notification;
import com.osondoson.server.domain.notification.repository.DeviceTokenRepository;
import com.osondoson.server.domain.notification.repository.NotificationRepository;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.Semaphore;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * 커밋된 알림 중 PENDING인 것을 집어서 받는 사람의 모든 기기로 보낸다.
 * 보내는 동안은 DB 트랜잭션을 잡지 않는다(집기, 보내기, 결과 적기를 나눈다).
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class PushDispatcher {

  private static final int BATCH = 100;
  private static final Duration STALE_CLAIM = Duration.ofMinutes(5);
  /** 동시에 보내는 알림 수. FCM v1은 HTTP/2라 이 정도는 작은 VM에서도 가볍다. */
  private static final int PARALLELISM = 16;
  /** 한 번 실행에 쓰는 시간. 넘기면 남은 알림은 다음 실행으로 넘긴다. STALE_CLAIM(5분)보다 충분히 짧아야 같은 줄을 두 번 집지 않는다. */
  private static final Duration SEND_BUDGET = Duration.ofSeconds(40);

  private final NotificationRepository notificationRepository;
  private final DeviceTokenRepository deviceTokenRepository;
  private final PushSender pushSender;
  private final TransactionTemplate transactionTemplate;
  private final Clock clock;

  /**
   * ScheduledJobs가 5초마다(push.dispatch-interval) 부른다. 세 단계로 나눈다.
   * 1. 짧은 트랜잭션으로 PENDING 줄을 100개까지 SENDING으로 바꾸며 집는다(SKIP LOCKED라 여러 대여도 안 겹친다).
   * 2. 트랜잭션 없이 FCM으로 보낸다. 보내는 동안 DB 커넥션과 락을 잡고 있지 않게 하려는 것이다.
   * 3. 다시 짧은 트랜잭션으로 결과를 적고 죽은 토큰을 지운다.
   * 2와 3 사이에 서버가 꺼지면 SENDING으로 남고, 5분 뒤 다시 집혀 한 번 더 갈 수 있다. 빠뜨리는 것보다 가끔 두 번 가는 쪽을 골랐다.
   */
  public void dispatch() {
    Instant now = Instant.now(clock);
    List<Notification> claimed = transactionTemplate.execute(
        status -> notificationRepository.claimForPush(now, now.minus(STALE_CLAIM), BATCH));
    if (claimed == null || claimed.isEmpty()) {
      return;
    }
    Map<UUID, List<DeviceToken>> devices = deviceTokenRepository
        .findAllByUserIdIn(claimed.stream().map(Notification::getRecipientId).collect(Collectors.toSet()))
        .stream()
        .collect(Collectors.groupingBy(DeviceToken::getUserId));

    Map<UUID, Outcome> outcomes = sendAll(claimed, devices);

    transactionTemplate.executeWithoutResult(status -> {
      outcomes.values().stream()
          .flatMap(outcome -> outcome.invalidTokens().stream())
          .distinct()
          .forEach(deviceTokenRepository::deleteByToken);
      for (Notification notification : notificationRepository.findAllByIdIn(outcomes.keySet())) {
        Outcome outcome = outcomes.get(notification.getId());
        if (outcome.result() == null) {
          notification.skipPush();
        } else if (outcome.result() == PushSender.Result.SENT) {
          notification.pushed();
        } else if (outcome.timedOut()) {
          notification.releasePush();
        } else {
          notification.pushFailed();
        }
      }
    });
  }

  /** 알림 하나를 보낸 결과. result가 null이면 보낼 기기가 없었다. timedOut이면 시간 안에 시작도 못 해 다음 실행으로 넘긴다. */
  private record Outcome(PushSender.Result result, Set<String> invalidTokens, boolean timedOut) {

    static Outcome later() {
      return new Outcome(PushSender.Result.RETRY, Set.of(), true);
    }
  }

  /**
   * 집은 알림을 가상 스레드로 동시에 보낸다. 동시에 나가는 알림은 [PARALLELISM]개까지다.
   * 동시에 보내는 이유: 스케줄러 스레드 하나로 100개 알림 곱하기 기기 수를 차례로 보내면(한 번 10초 시간 제한)
   * FCM이 느린 날 몇 분씩 걸리고, 그동안 다음 푸시가 쌓인다.
   * [SEND_BUDGET]이 지나면 아직 시작하지 않은 알림은 보내지 않고 PENDING으로 돌린다(시도 횟수는 그대로). 한 번 실행이 끝없이 길어지지 않게 하려는 것이다.
   * 알림 하나에서 예상 못 한 예외가 나도 그 알림만 RETRY로 적는다. 예전에는 예외 하나로 묶음 전체가 SENDING에 남았다.
   */
  private Map<UUID, Outcome> sendAll(List<Notification> claimed, Map<UUID, List<DeviceToken>> devices) {
    Instant deadline = Instant.now(clock).plus(SEND_BUDGET);
    Semaphore permits = new Semaphore(PARALLELISM);
    Map<UUID, Future<Outcome>> futures = new LinkedHashMap<>();
    try (ExecutorService executor = Executors.newVirtualThreadPerTaskExecutor()) {
      for (Notification notification : claimed) {
        List<DeviceToken> targets = devices.getOrDefault(notification.getRecipientId(), List.of());
        futures.put(notification.getId(), executor.submit(() -> {
          permits.acquire();
          try {
            if (Instant.now(clock).isAfter(deadline)) {
              return Outcome.later();
            }
            return sendToAll(notification, targets);
          } catch (RuntimeException exception) {
            log.warn("푸시를 보내다 예외가 났습니다. notificationId={}", notification.getId(), exception);
            return new Outcome(PushSender.Result.RETRY, Set.of(), false);
          } finally {
            permits.release();
          }
        }));
      }
    }
    Map<UUID, Outcome> outcomes = new HashMap<>();
    futures.forEach((id, future) -> outcomes.put(id, resultOf(future)));
    return outcomes;
  }

  /** 끝난 Future의 결과. executor를 닫은 뒤라 기다리지 않는다. 예외는 sendAll 안에서 이미 잡았으므로 여기 오는 것은 인터럽트뿐이다. */
  private static Outcome resultOf(Future<Outcome> future) {
    try {
      return future.get();
    } catch (InterruptedException exception) {
      Thread.currentThread().interrupt();
      return Outcome.later();
    } catch (ExecutionException exception) {
      return new Outcome(PushSender.Result.RETRY, Set.of(), false);
    }
  }

  /** 받는 사람의 기기 전부로 보낸다. 하나라도 갔으면 SENT, 하나도 못 갔는데 다시 보낼 만하면 RETRY, 기기가 없거나 모두 죽은 토큰이면 null(보낼 곳 없음). */
  private Outcome sendToAll(Notification notification, List<DeviceToken> targets) {
    PushSender.PushMessage message = new PushSender.PushMessage(
        notification.getTitle(),
        notification.getDetail(),
        dataOf(notification));
    boolean anySent = false;
    boolean anyRetry = false;
    Set<String> invalidTokens = new HashSet<>();
    for (DeviceToken device : targets) {
      PushSender.Result result = pushSender.send(device.getToken(), message);
      if (result == PushSender.Result.SENT) {
        anySent = true;
      } else if (result == PushSender.Result.INVALID_TOKEN) {
        invalidTokens.add(device.getToken());
      } else {
        anyRetry = true;
      }
    }
    PushSender.Result result = null;
    if (anySent) {
      result = PushSender.Result.SENT;
    } else if (anyRetry) {
      result = PushSender.Result.RETRY;
    }
    return new Outcome(result, invalidTokens, false);
  }

  /** 푸시의 data. 앱이 알림을 눌렀을 때 열 화면을 kind와 targetId로 고른다. */
  private static Map<String, String> dataOf(Notification notification) {
    Map<String, String> data = new HashMap<>();
    data.put("notificationId", notification.getId().toString());
    data.put("kind", notification.getKind().name());
    data.put("familyId", notification.getFamilyId().toString());
    if (notification.getTargetId() != null) {
      data.put("targetId", notification.getTargetId());
    }
    return data;
  }
}
