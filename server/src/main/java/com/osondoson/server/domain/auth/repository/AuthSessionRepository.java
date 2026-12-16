package com.osondoson.server.domain.auth.repository;

import com.osondoson.server.domain.auth.entity.AuthSession;
import com.osondoson.server.domain.auth.entity.SessionRevokeReason;
import java.time.Instant;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface AuthSessionRepository extends JpaRepository<AuthSession, UUID> {

  /**
   * 엔티티 수정 대신 바로 UPDATE를 실행한다. Hibernate는 flush 때 INSERT를 UPDATE보다 먼저 보내서,
   * 엔티티로 처리하면 새 세션 INSERT가 (user_id, device_id) 부분 유니크 인덱스에 먼저 걸리기 때문이다.
   */
  @Modifying
  @Query("""
      update AuthSession s
         set s.revokedAt = :now, s.revokeReason = :reason
       where s.userId = :userId
         and s.deviceId = :deviceId
         and s.revokedAt is null
      """)
  int revokeActiveSession(
      @Param("userId") UUID userId,
      @Param("deviceId") String deviceId,
      @Param("reason") SessionRevokeReason reason,
      @Param("now") Instant now);
}
