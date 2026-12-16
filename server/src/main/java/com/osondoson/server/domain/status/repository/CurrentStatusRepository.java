package com.osondoson.server.domain.status.repository;

import com.osondoson.server.domain.status.entity.CurrentStatus;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

/** 사람마다 한 줄이라 PK(userId)로만 읽는다. findAllById로 가족 전체를 한 번에 읽는다. */
public interface CurrentStatusRepository extends JpaRepository<CurrentStatus, UUID> {
}
