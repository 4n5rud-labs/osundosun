package com.osondoson.server.domain.notification.repository;

import com.osondoson.server.domain.notification.entity.Notification;
import java.time.Instant;
import java.util.Collection;
import com.osondoson.server.domain.notification.entity.NotificationKind;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface NotificationRepository extends JpaRepository<Notification, UUID> {

  /** 최신순 한 쪽. (created_at, id)가 커서보다 작은 것만 읽는다. */
  @Query(
      value = "SELECT * FROM notification WHERE recipient_id = :recipientId "
          + "AND (created_at, id) < (:cursorAt, :cursorId) "
          + "ORDER BY created_at DESC, id DESC LIMIT :limit",
      nativeQuery = true)
  List<Notification> findPage(UUID recipientId, Instant cursorAt, UUID cursorId, int limit);

  @Query(
      value = "SELECT * FROM notification WHERE recipient_id = :recipientId AND family_id = :familyId "
          + "AND (created_at, id) < (:cursorAt, :cursorId) "
          + "ORDER BY created_at DESC, id DESC LIMIT :limit",
      nativeQuery = true)
  /** findPage와 같고 한 가족만 본다. */
  List<Notification> findPageInFamily(
      UUID recipientId, UUID familyId, Instant cursorAt, UUID cursorId, int limit);

  /** 안 읽은 알림 수. */
  long countByRecipientIdAndReadAtIsNull(UUID recipientId);

  /** 안 읽은 알림을 모두 읽음으로. 영속성 컨텍스트를 비워 같은 트랜잭션에서 옛 값을 보지 않게 한다. */
  @Modifying(flushAutomatically = true, clearAutomatically = true)
  @Query("update Notification n set n.readAt = :now where n.recipientId = :recipientId and n.readAt is null")
  int markAllRead(UUID recipientId, Instant now);

  /**
   * 보낼 알림을 집는다. 서버가 여러 대여도 같은 줄을 두 번 집지 않게 SKIP LOCKED로 잠그고 SENDING으로 바꾼다.
   * SENDING인 채로 staleBefore보다 오래된 줄은 보내다 꺼진 것으로 보고 다시 집는다.
   */
  @Query(
      value = "UPDATE notification SET push_status = 'SENDING', push_claimed_at = :now "
          + "WHERE id IN (SELECT id FROM notification "
          + "  WHERE push_status = 'PENDING' OR (push_status = 'SENDING' AND push_claimed_at < :staleBefore) "
          + "  ORDER BY created_at LIMIT :limit FOR UPDATE SKIP LOCKED) "
          + "RETURNING *",
      nativeQuery = true)
  List<Notification> claimForPush(Instant now, Instant staleBefore, int limit);

  /** PushDispatcher가 결과를 적을 줄들을 다시 읽는다(집을 때 받은 엔티티는 트랜잭션 밖이라 변경 감지가 안 된다). */
  List<Notification> findAllByIdIn(Collection<UUID> ids);

  /** Notifier.mergeRecent가 합칠 최근 상태 알림을 찾는다. */
  List<Notification> findAllByFamilyIdAndActorIdAndKindAndCreatedAtAfter(
      UUID familyId, UUID actorId, NotificationKind kind, Instant after);

  /** NotificationCleanupJob가 90일 지난 알림을 지운다. */
  @Modifying
  @Query("delete from Notification n where n.createdAt < :before")
  int deleteOlderThan(Instant before);
}
