package com.osondoson.server.domain.poll.repository;

import com.osondoson.server.domain.poll.entity.Poll;
import jakarta.persistence.LockModeType;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface PollRepository extends JpaRepository<Poll, UUID> {

  /** 잠금 없이 읽는다. 조회 화면용. */
  Optional<Poll> findByIdAndFamilyId(UUID id, UUID familyId);

  /**
   * 표 바꾸기, 선택지 더하기, 끝내기는 투표 줄을 잠그고 한다. 끝내기와 표가 엇갈리거나
   * 같은 사람의 요청 두 개가 겹쳐 유니크 위반이 나는 것을 막는다.
   */
  @Lock(LockModeType.PESSIMISTIC_WRITE)
  @Query("select p from Poll p where p.id = :id and p.familyId = :familyId")
  Optional<Poll> findForUpdate(UUID id, UUID familyId);

  /** 가족의 모든 투표. 정렬(받는 중 먼저)은 마감 시각 계산이 필요해서 서비스가 다시 한다. */
  List<Poll> findAllByFamilyIdOrderByCreatedAtDesc(UUID familyId);

  /** 선택지와 표는 DB가 CASCADE로 지운다. JPA delete는 자식 줄을 모르니 바로 DELETE 한다. */
  @Modifying(flushAutomatically = true, clearAutomatically = true)
  @Query("delete from Poll p where p.id = :id")
  void deleteDirectly(UUID id);
}
