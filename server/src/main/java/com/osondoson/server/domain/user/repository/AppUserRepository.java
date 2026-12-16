package com.osondoson.server.domain.user.repository;

import com.osondoson.server.domain.user.entity.AppUser;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface AppUserRepository extends JpaRepository<AppUser, UUID> {
}
