package com.osondoson.server.domain.media;

import com.osondoson.server.domain.family.FamilyAccess;
import com.osondoson.server.domain.media.dto.CreateUploadRequest;
import com.osondoson.server.domain.media.dto.UploadResponse;
import com.osondoson.server.domain.media.entity.MediaObject;
import com.osondoson.server.domain.media.repository.MediaObjectRepository;
import com.osondoson.server.domain.media.storage.ObjectStorage;
import com.osondoson.server.global.error.CustomException;
import java.time.Clock;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.Semaphore;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

/**
 * 사진 파일. 다른 도메인(앨범, 위시, 버킷)은 mediaId만 들고, 붙일 때 attach, 보여 줄 때 urlsOf를 쓴다.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class MediaService {

  private static final long MAX_BYTES = 20L * 1024 * 1024;
  private static final long MAX_THUMB_BYTES = 1024L * 1024;
  /** checkUploaded가 저장소에 동시에 보내는 HEAD 수의 상한. */
  private static final int HEAD_PARALLELISM = 8;
  private static final String THUMB_CONTENT_TYPE = "image/jpeg";
  private static final Map<String, String> EXTENSIONS = Map.of(
      "image/jpeg", "jpg",
      "image/png", "png",
      "image/heic", "heic",
      "image/heif", "heif",
      "image/webp", "webp");

  private final MediaObjectRepository mediaObjectRepository;
  private final ObjectStorage objectStorage;
  private final FamilyAccess familyAccess;
  private final Clock clock;

  /**
   * MediaController.createUpload가 부른다. 형식(jpeg, png, heic, heif, webp)과 크기(원본 20MB, 작은 사진 1MB)를 먼저 본다.
   * 작은 사진 크기를 보냈으면 작은 사진 주소도 같이 준다. 서버가 썸네일을 만들지 않고 앱이 만드는 이유: 서버에 이미지 처리 라이브러리와 CPU를 쓰지 않으려는 것이다.
   */
  @Transactional
  public UploadResponse createUpload(UUID familyId, UUID userId, CreateUploadRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    String contentType = request.contentType().strip().toLowerCase();
    String extension = EXTENSIONS.get(contentType);
    if (extension == null) {
      throw new CustomException(MediaErrorCode.MEDIA_TYPE_UNSUPPORTED);
    }
    if (request.sizeBytes() > MAX_BYTES) {
      throw new CustomException(MediaErrorCode.MEDIA_TOO_LARGE);
    }
    Long thumbBytes = request.thumbSizeBytes();
    if (thumbBytes != null && thumbBytes > MAX_THUMB_BYTES) {
      throw new CustomException(MediaErrorCode.MEDIA_THUMB_TOO_LARGE);
    }
    MediaObject media =
        MediaObject.pending(familyId, userId, extension, contentType, request.sizeBytes(), Instant.now(clock));
    if (thumbBytes != null) {
      media.planThumbnail();
    }
    mediaObjectRepository.save(media);
    ObjectStorage.PresignedUpload upload =
        objectStorage.presignUpload(media.getObjectKey(), contentType, request.sizeBytes());
    if (thumbBytes == null) {
      return new UploadResponse(
          media.getId(), upload.url(), upload.method(), upload.headers(), upload.expiresAt(), null, null);
    }
    ObjectStorage.PresignedUpload thumb =
        objectStorage.presignUpload(media.getThumbKey(), THUMB_CONTENT_TYPE, thumbBytes);
    return new UploadResponse(
        media.getId(), upload.url(), upload.method(), upload.headers(), upload.expiresAt(),
        thumb.url(), thumb.headers());
  }

  /**
   * 저장소에 파일이 정말 올라왔는지 확인한 결과. [checkUploaded]가 만들고 [attach]가 받는다.
   * missingThumbs: 작은 사진을 올리겠다고 했는데 저장소에 없는 mediaId. attach가 이 파일들은 원본만 쓰게 바꾼다.
   */
  public record UploadCheck(Set<UUID> missingThumbs) {
  }

  /**
   * 붙이기 전에 저장소(R2)에 파일이 있는지 HEAD로 확인한다. AlbumService.upload가 트랜잭션을 열기 전에 부른다.
   * 이 메서드에 @Transactional이 없는 이유: HEAD는 한 번에 50~150ms 걸리는 네트워크 호출이고, 30장이면 원본과 작은 사진을 합쳐 60번이다.
   * 트랜잭션 안에서 하면 그동안 DB 연결(운영은 5개)을 붙잡아 다른 요청이 모두 기다린다. 그래서 DB 일은 짧게 끝내고 HEAD는 밖에서 한다.
   * HEAD는 가상 스레드로 동시에 보내되 [HEAD_PARALLELISM]개까지만 겹치게 한다(작은 VM에서 소켓을 한꺼번에 열지 않게).
   * 막는 경우: 남의 mediaId(MEDIA_NOT_FOUND), 이미 붙인 것(MEDIA_ALREADY_USED), 원본이 없는 것(MEDIA_NOT_UPLOADED).
   * 여기서 본 상태는 attach가 트랜잭션 안에서 한 번 더 확인한다(그사이 다른 요청이 같은 파일을 붙였을 수 있다).
   */
  public UploadCheck checkUploaded(UUID familyId, UUID userId, List<UUID> mediaIds) {
    List<MediaObject> media = mediaObjectRepository.findAllById(mediaIds);
    Map<UUID, MediaObject> found = media.stream()
        .collect(Collectors.toMap(MediaObject::getId, Function.identity()));
    for (UUID mediaId : mediaIds) {
      requireAttachable(found.get(mediaId), familyId, userId);
    }
    Set<UUID> missingThumbs = ConcurrentHashMap.newKeySet();
    Semaphore permits = new Semaphore(HEAD_PARALLELISM);
    try (ExecutorService executor = Executors.newVirtualThreadPerTaskExecutor()) {
      List<Future<Boolean>> originals = mediaIds.stream()
          .map(found::get)
          .map(item -> executor.submit(() -> {
            permits.acquire();
            try {
              if (item.hasThumbnail() && !objectStorage.exists(item.getThumbKey())) {
                missingThumbs.add(item.getId());
              }
              return objectStorage.exists(item.getObjectKey());
            } finally {
              permits.release();
            }
          }))
          .toList();
      for (Future<Boolean> original : originals) {
        if (!Boolean.TRUE.equals(original.get())) {
          throw new CustomException(MediaErrorCode.MEDIA_NOT_UPLOADED);
        }
      }
    } catch (InterruptedException exception) {
      Thread.currentThread().interrupt();
      throw new IllegalStateException("upload check interrupted", exception);
    } catch (ExecutionException exception) {
      if (exception.getCause() instanceof RuntimeException runtime) {
        throw runtime;
      }
      throw new IllegalStateException(exception.getCause());
    }
    return new UploadCheck(Set.copyOf(missingThumbs));
  }

  /**
   * 위시처럼 한 장만 붙이는 곳이 부른다. 확인(HEAD 한두 번)과 붙이기를 한 번에 한다. 한 장이라 트랜잭션 안에서 해도 짧다.
   * 여러 장을 붙이는 앨범은 [checkUploaded]를 트랜잭션 밖에서 먼저 부르고 [attach(UUID, UUID, List, UploadCheck)]를 쓴다.
   */
  @Transactional
  public List<MediaObject> attach(UUID familyId, UUID userId, List<UUID> mediaIds) {
    return attach(familyId, userId, mediaIds, checkUploaded(familyId, userId, mediaIds));
  }

  /**
   * 확인이 끝난 파일을 붙인다(PENDING에서 ATTACHED로). 받은 순서대로 돌려준다. 네트워크 호출 없이 DB만 본다.
   * 소유자와 상태를 다시 보는 이유: checkUploaded와 이 트랜잭션 사이에 같은 파일이 다른 요청으로 붙었을 수 있다.
   * 작은 사진만 안 올라왔으면 실패로 보지 않고 원본만 쓴다(작은 사진 업로드가 실패해도 사진은 올라가게).
   */
  @Transactional
  public List<MediaObject> attach(UUID familyId, UUID userId, List<UUID> mediaIds, UploadCheck check) {
    Map<UUID, MediaObject> found = mediaObjectRepository.findAllById(mediaIds)
        .stream()
        .collect(Collectors.toMap(MediaObject::getId, Function.identity()));
    Instant now = Instant.now(clock);
    return mediaIds.stream()
        .map(mediaId -> {
          MediaObject media = found.get(mediaId);
          requireAttachable(media, familyId, userId);
          if (check.missingThumbs().contains(mediaId)) {
            media.dropThumbnail();
          }
          media.attach(now);
          return media;
        })
        .toList();
  }

  /** 이 가족의 이 사람이 받은, 아직 붙이지 않은 파일인지. checkUploaded와 attach가 같은 규칙을 쓰게 한 곳에 둔다. */
  private static void requireAttachable(MediaObject media, UUID familyId, UUID userId) {
    if (media == null || !media.getFamilyId().equals(familyId) || !media.getOwnerId().equals(userId)) {
      throw new CustomException(MediaErrorCode.MEDIA_NOT_FOUND);
    }
    if (!media.isPending()) {
      throw new CustomException(MediaErrorCode.MEDIA_ALREADY_USED);
    }
  }

  /** 목록용 주소. 작은 사진이 있으면 그 주소, 없으면 원본 주소. 없는 id는 빠진다. 앨범 격자, 폴더 표지, 버킷 사진이 쓴다. */
  @Transactional(readOnly = true)
  public Map<UUID, String> thumbUrlsOf(Collection<UUID> mediaIds) {
    return mediaObjectRepository.findAllById(mediaIds)
        .stream()
        .collect(Collectors.toMap(
            MediaObject::getId,
            media -> objectStorage.presignDownload(media.hasThumbnail() ? media.getThumbKey() : media.getObjectKey())));
  }

  /** 전체 내려받기용. 원본 주소와 확장자(앱이 파일 이름을 만들 때 쓴다). */
  public record Download(String url, String extension) {
  }

  /** FamilyExportService가 부른다. 원본 주소와 확장자. 없는 id는 빠진다. */
  @Transactional(readOnly = true)
  public Map<UUID, Download> downloadsOf(Collection<UUID> mediaIds) {
    return mediaObjectRepository.findAllById(mediaIds)
        .stream()
        .collect(Collectors.toMap(
            MediaObject::getId,
            media -> new Download(
                objectStorage.presignDownload(media.getObjectKey()),
                media.getObjectKey().substring(media.getObjectKey().lastIndexOf('.') + 1))));
  }

  /** 원본 내려받기 주소(presigned, 1시간). 없는 id는 빠진다. 여러 id를 한 번에 읽어 서명한다. */
  @Transactional(readOnly = true)
  public Map<UUID, String> urlsOf(Collection<UUID> mediaIds) {
    return mediaObjectRepository.findAllById(mediaIds)
        .stream()
        .collect(Collectors.toMap(MediaObject::getId, media -> objectStorage.presignDownload(media.getObjectKey())));
  }

  /**
   * 줄을 지우고, 파일은 트랜잭션이 커밋된 뒤에 지운다. 롤백되면 줄이 되살아나는데 파일이 이미 없으면 깨진 사진이 되기 때문이다.
   * 이 파일을 가리키는 줄(사진, 위시)은 부르는 쪽이 먼저 지우거나 FK가 SET NULL로 비운다. 트랜잭션 밖에서 부르면 바로 지운다.
   */
  @Transactional
  public void delete(UUID mediaId) {
    mediaObjectRepository.findById(mediaId).ifPresent(media -> {
      mediaObjectRepository.delete(media);
      List<String> keys = media.hasThumbnail()
          ? List.of(media.getObjectKey(), media.getThumbKey())
          : List.of(media.getObjectKey());
      if (!TransactionSynchronizationManager.isSynchronizationActive()) {
        keys.forEach(this::deleteFileQuietly);
        return;
      }
      TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
        @Override
        public void afterCommit() {
          keys.forEach(MediaService.this::deleteFileQuietly);
        }
      });
    });
  }

  /** 파일 삭제 실패는 로그만 남긴다. 이미 커밋된 뒤라 사용자 요청을 실패로 돌릴 수 없고, 남은 파일은 저장소에서 따로 정리할 수 있다. */
  private void deleteFileQuietly(String key) {
    try {
      objectStorage.delete(key);
    } catch (RuntimeException exception) {
      log.warn("사진 파일을 지우지 못했습니다. key={}", key, exception);
    }
  }
}
