package com.osondoson.server.domain.user;

import com.github.benmanes.caffeine.cache.Cache;
import com.github.benmanes.caffeine.cache.Caffeine;
import com.osondoson.server.domain.user.entity.AppUser;
import com.osondoson.server.domain.user.entity.UserStatus;
import com.osondoson.server.domain.user.repository.AppUserRepository;
import java.time.Duration;
import java.util.Optional;
import java.util.UUID;
import org.springframework.stereotype.Component;

/**
 * 인증된 요청마다 DB를 조회하지 않도록 사용자 상태를 잠깐 캐시한다.
 * 그래서 계정을 비활성화하면 최대 CACHE_TTL 동안은 기존 액세스 토큰이 계속 통과할 수 있다.
 */
@Component
public class UserStatusCache {

  private static final Duration CACHE_TTL = Duration.ofMinutes(1);
  private static final long MAXIMUM_SIZE = 10_000;

  private final AppUserRepository appUserRepository;
  private final Cache<UUID, UserStatus> cache;

  public UserStatusCache(AppUserRepository appUserRepository) {
    this.appUserRepository = appUserRepository;
    this.cache = Caffeine.newBuilder()
        .expireAfterWrite(CACHE_TTL)
        .maximumSize(MAXIMUM_SIZE)
        .build();
  }

  /** UserStatusInterceptor가 요청마다 부른다. 캐시에 없으면 DB에서 읽어 1분 동안 둔다. 사용자가 없으면 null을 돌려준다. */
  public UserStatus findStatus(UUID userId) {
    return cache.get(userId, this::loadStatus);
  }

  /** 상태가 바뀌는 곳(이름 정하기로 ACTIVE가 될 때, 탈퇴)에서 부른다. 1분을 기다리지 않고 바로 반영하려는 것이다. */
  public void evict(UUID userId) {
    cache.invalidate(userId);
  }

  private UserStatus loadStatus(UUID userId) {
    Optional<AppUser> user = appUserRepository.findById(userId);
    if (user.isEmpty()) {
      return null;
    }
    return user.get().getStatus();
  }
}
