package com.osondoson.server.domain.status.repository;

import com.osondoson.server.domain.status.entity.StatusReaction;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

/** 하트와 답장 기록. 지금은 쓰기만 하고 읽는 화면은 없다(받은 쪽은 알림으로 본다). */
public interface StatusReactionRepository extends JpaRepository<StatusReaction, UUID> {
}
