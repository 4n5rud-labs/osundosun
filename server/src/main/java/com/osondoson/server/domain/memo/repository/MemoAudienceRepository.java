package com.osondoson.server.domain.memo.repository;

import com.osondoson.server.domain.memo.entity.MemoAudience;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface MemoAudienceRepository extends JpaRepository<MemoAudience, UUID> {

  /** 여러 메모의 볼 사람을 한 번에. */
  List<MemoAudience> findAllByMemoIdIn(Collection<UUID> memoIds);

  /** 고치기 때 볼 사람을 "모두 지우고 다시 넣기"로 바꾼다. */
  @Modifying(flushAutomatically = true, clearAutomatically = true)
  @Query("delete from MemoAudience a where a.memoId = :memoId")
  void deleteAllByMemoId(UUID memoId);
}
