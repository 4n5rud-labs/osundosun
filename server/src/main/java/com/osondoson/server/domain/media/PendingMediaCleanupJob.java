package com.osondoson.server.domain.media;

import com.osondoson.server.domain.media.entity.MediaObject;
import com.osondoson.server.domain.media.entity.MediaStatus;
import com.osondoson.server.domain.media.repository.MediaObjectRepository;
import com.osondoson.server.domain.media.storage.ObjectStorage;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Limit;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/** 올리기만 하고 어디에도 붙지 않은 파일을 하루 뒤에 지운다(앱이 중간에 꺼진 경우). */
@Slf4j
@Component
@RequiredArgsConstructor
public class PendingMediaCleanupJob {

  private static final Duration KEEP_PENDING = Duration.ofDays(1);
  private static final int BATCH = 200;

  private final MediaObjectRepository mediaObjectRepository;
  private final ObjectStorage objectStorage;

  /** ScheduledJobs가 매시 30분에 부른다. 하루 넘게 PENDING인 파일을 200개씩 지운다. 하나가 실패해도 나머지는 계속 지운다. */
  @Transactional
  public void runAt(Instant now) {
    Instant before = now.minus(KEEP_PENDING);
    List<MediaObject> abandoned =
        mediaObjectRepository.findAllByStatusAndCreatedAtBefore(MediaStatus.PENDING, before, Limit.of(BATCH));
    for (MediaObject media : abandoned) {
      try {
        objectStorage.delete(media.getObjectKey());
        if (media.hasThumbnail()) {
          objectStorage.delete(media.getThumbKey());
        }
        mediaObjectRepository.delete(media);
      } catch (RuntimeException exception) {
        log.warn("올리다 만 파일을 지우지 못했습니다. key={}", media.getObjectKey(), exception);
      }
    }
  }
}
