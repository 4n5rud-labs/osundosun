package com.osondoson.server.domain.notification.repository;

import com.osondoson.server.domain.notification.entity.DeviceToken;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface DeviceTokenRepository extends JpaRepository<DeviceToken, UUID> {

  /** 여러 사람의 기기를 한 번에. */
  List<DeviceToken> findAllByUserIdIn(Collection<UUID> userIds);

  /** 같은 휴대폰에서 다른 계정으로 로그인하면 토큰이 같다. 그 토큰은 새 계정 것만 남긴다. */
  @Modifying(flushAutomatically = true)
  @Query(
      value = "DELETE FROM device_token WHERE token = :token AND NOT (user_id = :userId AND device_id = :deviceId)",
      nativeQuery = true)
  void deleteOtherOwners(String token, UUID userId, String deviceId);

  @Modifying(flushAutomatically = true, clearAutomatically = true)
  @Query(
      value = "INSERT INTO device_token (id, user_id, device_id, token, platform, updated_at) "
          + "VALUES (gen_random_uuid(), :userId, :deviceId, :token, :platform, :now) "
          + "ON CONFLICT (user_id, device_id) DO UPDATE "
          + "SET token = EXCLUDED.token, platform = EXCLUDED.platform, updated_at = EXCLUDED.updated_at",
      nativeQuery = true)
  /** (사람, 기기)마다 한 줄. 있으면 토큰을 바꾼다. */
  void upsert(UUID userId, String deviceId, String token, String platform, Instant now);

  /** 로그아웃한 기기를 지운다. */
  @Modifying
  @Query("delete from DeviceToken d where d.userId = :userId and d.deviceId = :deviceId")
  int deleteByUserIdAndDeviceId(UUID userId, String deviceId);

  /** FCM이 죽었다고 한 토큰을 지운다. */
  @Modifying
  @Query("delete from DeviceToken d where d.token = :token")
  int deleteByToken(String token);
}
