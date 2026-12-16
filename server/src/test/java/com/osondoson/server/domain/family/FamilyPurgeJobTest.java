package com.osondoson.server.domain.family;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.doThrow;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.osondoson.server.domain.family.repository.FamilyRepository;
import com.osondoson.server.domain.media.entity.MediaObject;
import com.osondoson.server.domain.media.repository.MediaObjectRepository;
import com.osondoson.server.domain.media.storage.ObjectStorage;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.data.domain.Limit;
import org.springframework.transaction.support.TransactionCallback;
import org.springframework.transaction.support.TransactionTemplate;

/** 파일을 먼저 지우고, 파일 삭제가 실패하면 DB 줄을 남겨 다음 날 다시 시도하는지 본다. */
class FamilyPurgeJobTest {

  private final FamilyRepository familyRepository = mock(FamilyRepository.class);
  private final MediaObjectRepository mediaObjectRepository = mock(MediaObjectRepository.class);
  private final ObjectStorage objectStorage = mock(ObjectStorage.class);
  private final TransactionTemplate transactionTemplate = mock(TransactionTemplate.class);
  private final Instant now = Instant.parse("2026-12-10T19:20:00Z");
  private final Instant before = now.minus(FamilyPurgeJob.KEEP_DELETED);
  private final FamilyPurgeJob job = new FamilyPurgeJob(
      familyRepository, mediaObjectRepository, objectStorage, transactionTemplate);

  @SuppressWarnings("unchecked")
  private void runCallbacksDirectly() {
    when(transactionTemplate.execute(any())).thenAnswer(call ->
        ((TransactionCallback<Integer>) call.getArgument(0)).doInTransaction(null));
  }

  private MediaObject media(String key, String thumbKey) {
    MediaObject media = mock(MediaObject.class);
    when(media.getObjectKey()).thenReturn(key);
    when(media.hasThumbnail()).thenReturn(thumbKey != null);
    when(media.getThumbKey()).thenReturn(thumbKey);
    return media;
  }

  @Test
  void deletesFilesThenFamily() {
    UUID familyId = UUID.randomUUID();
    runCallbacksDirectly();
    when(familyRepository.findIdsDeletedBefore(eq(before), any(Limit.class))).thenReturn(List.of(familyId));
    MediaObject photo = media("f/a.jpg", "f/a_thumb.jpg");
    MediaObject plain = media("f/b.jpg", null);
    when(mediaObjectRepository.findAllByFamilyId(familyId)).thenReturn(List.of(photo, plain));
    when(familyRepository.purge(familyId, before)).thenReturn(1);

    assertThat(job.runAt(now)).isEqualTo(1);
    verify(objectStorage).delete("f/a.jpg");
    verify(objectStorage).delete("f/a_thumb.jpg");
    verify(objectStorage).delete("f/b.jpg");
    verify(familyRepository).purge(familyId, before);
  }

  @Test
  void keepsFamilyRowWhenFileDeleteFailsAndContinuesWithOthers() {
    UUID broken = UUID.randomUUID();
    UUID fine = UUID.randomUUID();
    runCallbacksDirectly();
    when(familyRepository.findIdsDeletedBefore(eq(before), any(Limit.class))).thenReturn(List.of(broken, fine));
    MediaObject stuck = media("f/stuck.jpg", null);
    when(mediaObjectRepository.findAllByFamilyId(broken)).thenReturn(List.of(stuck));
    when(mediaObjectRepository.findAllByFamilyId(fine)).thenReturn(List.of());
    doThrow(new RuntimeException("storage down")).when(objectStorage).delete("f/stuck.jpg");
    when(familyRepository.purge(fine, before)).thenReturn(1);

    assertThat(job.runAt(now)).isEqualTo(1);
    verify(familyRepository, never()).purge(broken, before);
    verify(familyRepository).purge(fine, before);
  }
}
