package com.osondoson.server.domain.family;

import com.osondoson.server.domain.family.repository.FamilyRepository;
import com.osondoson.server.domain.media.entity.MediaObject;
import com.osondoson.server.domain.media.repository.MediaObjectRepository;
import com.osondoson.server.domain.media.storage.ObjectStorage;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Limit;
import org.springframework.stereotype.Component;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * 빈 가족(마지막 사람이 나가 deleted_at이 찍힌 가족)을 30일 뒤 완전히 지운다. 사진 파일도 저장소에서 지운다(결정 2026-11-04).
 *
 * <p>30일을 두는 이유: 실수로 마지막 사람이 나갔을 때 운영자가 DB에서 deleted_at을 비우고 구성원 줄을 되살릴 여유다.
 * 지워진 가족에는 구성원도 쓸 수 있는 초대도 없어서, 앱 안에서 스스로 다시 들어갈 방법은 없다.
 *
 * <p>순서: 저장소 파일을 먼저 지우고 그다음 DB 줄을 지운다. 반대로 하면 DB가 먼저 지워진 뒤 파일 삭제가 실패했을 때
 * 어떤 파일이 남았는지 알 길이 없어 파일이 영영 남는다. 지금 순서면 파일 삭제가 실패해도 DB 줄이 남아 다음 날 다시 시도한다.
 * 이미 지운 파일을 다시 지워도 저장소는 오류를 내지 않는다(S3 DeleteObject).
 *
 * <p>가족마다 따로 트랜잭션을 쓴다. 한 가족이 실패해도 다른 가족은 지워지게 하려고다.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class FamilyPurgeJob {

  static final Duration KEEP_DELETED = Duration.ofDays(30);
  private static final int BATCH = 50;

  private final FamilyRepository familyRepository;
  private final MediaObjectRepository mediaObjectRepository;
  private final ObjectStorage objectStorage;
  private final TransactionTemplate transactionTemplate;

  /**
   * ScheduledJobs가 매일 새벽 4시 20분(한국 시간)에 부르고, 테스트는 시각을 정해 직접 부른다. 완전히 지운 가족 수를 돌려준다.
   * 한 번에 50가족까지만 본다. 남은 가족은 다음 날 이어서 지운다.
   */
  public int runAt(Instant now) {
    Instant before = now.minus(KEEP_DELETED);
    List<UUID> familyIds = familyRepository.findIdsDeletedBefore(before, Limit.of(BATCH));
    int purged = 0;
    for (UUID familyId : familyIds) {
      if (purgeOne(familyId, before)) {
        purged++;
      }
    }
    if (purged > 0) {
      log.info("빈 가족 {}개를 완전히 지웠습니다.", purged);
    }
    return purged;
  }

  private boolean purgeOne(UUID familyId, Instant before) {
    try {
      deleteFiles(familyId);
      Integer deleted = transactionTemplate.execute(status -> familyRepository.purge(familyId, before));
      return deleted != null && deleted > 0;
    } catch (RuntimeException exception) {
      log.warn("빈 가족을 지우지 못했습니다. 다음 날 다시 시도합니다. familyId={}", familyId, exception);
      return false;
    }
  }

  /** 원본과 썸네일을 모두 지운다. 하나라도 실패하면 예외가 올라가 이 가족의 DB 줄은 남는다. */
  private void deleteFiles(UUID familyId) {
    for (MediaObject media : mediaObjectRepository.findAllByFamilyId(familyId)) {
      objectStorage.delete(media.getObjectKey());
      if (media.hasThumbnail()) {
        objectStorage.delete(media.getThumbKey());
      }
    }
  }
}
