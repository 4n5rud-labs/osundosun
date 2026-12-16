package com.osondoson.server.domain.user.repository;

import com.osondoson.server.domain.auth.social.Provider;
import com.osondoson.server.domain.user.entity.UserIdentity;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface UserIdentityRepository extends JpaRepository<UserIdentity, UUID> {

  /** 소셜 계정으로 우리 신원 줄을 찾는다. (provider, subject)에 유니크 인덱스가 있어 하나만 나온다. AuthService가 로그인 때 부른다. */
  Optional<UserIdentity> findByProviderAndSubject(Provider provider, String subject);
}
