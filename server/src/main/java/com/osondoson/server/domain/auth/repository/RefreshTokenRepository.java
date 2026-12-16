package com.osondoson.server.domain.auth.repository;

import com.osondoson.server.domain.auth.entity.RefreshToken;
import jakarta.persistence.LockModeType;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface RefreshTokenRepository extends JpaRepository<RefreshToken, UUID> {

  /**
   * 같은 토큰으로 동시에 refresh가 들어와도 한 요청씩 처리되도록 행 잠금을 건다.
   */
  @Lock(LockModeType.PESSIMISTIC_WRITE)
  @Query("select t from RefreshToken t where t.tokenHash = :tokenHash")
  Optional<RefreshToken> findByTokenHashForUpdate(@Param("tokenHash") byte[] tokenHash);

  /** 재시도 판정 때 교체된 다음 토큰을 잠그고 읽는다. 같은 재시도가 두 번 와도 다음 토큰을 한 번만 교체하게 하려는 것이다. */
  @Lock(LockModeType.PESSIMISTIC_WRITE)
  @Query("select t from RefreshToken t where t.id = :id")
  Optional<RefreshToken> findByIdForUpdate(@Param("id") UUID id);

  /** 만료가 threshold보다 이른 토큰을 한 번에 지우고 지운 개수를 돌려준다. RefreshTokenCleanupJob가 부른다. */
  @Modifying
  @Query("delete from RefreshToken t where t.expiresAt < :threshold")
  int deleteExpiredBefore(@Param("threshold") Instant threshold);
}
