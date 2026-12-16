package com.osondoson.server.domain.export;

import com.osondoson.server.domain.album.entity.AlbumFolder;
import com.osondoson.server.domain.album.entity.Photo;
import com.osondoson.server.domain.album.repository.AlbumFolderRepository;
import com.osondoson.server.domain.album.repository.PhotoRepository;
import com.osondoson.server.domain.family.FamilyAccess;
import com.osondoson.server.domain.family.FamilyService;
import com.osondoson.server.domain.family.entity.Family;
import com.osondoson.server.domain.media.MediaService;
import com.osondoson.server.domain.media.storage.StorageProperties;
import com.osondoson.server.domain.memo.MemoService;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class FamilyExportService {

  private static final DateTimeFormatter FILE_TIME = DateTimeFormatter.ofPattern("yyyyMMdd_HHmmss");

  private final FamilyAccess familyAccess;
  private final FamilyService familyService;
  private final PhotoRepository photoRepository;
  private final AlbumFolderRepository albumFolderRepository;
  private final MediaService mediaService;
  private final MemoService memoService;
  private final StorageProperties storageProperties;
  private final Clock clock;

  /**
   * FamilyExportController.export가 부른다. 구성원이면 누구나.
   * 사진은 찍은 순서대로, 파일 이름은 "찍은때_id앞8자리.확장자"(가족 시간대). 이름순 정렬이 곧 시간순이 되고, 같은 초에 찍은 사진도 겹치지 않는다.
   * 파일이 아직 올라가지 않은 사진(downloads에 없음)은 뺀다. 메모는 MemoService.getMemos를 그대로 써서 볼 수 있는 범위 규칙을 한곳에서만 정한다.
   */
  @Transactional(readOnly = true)
  public FamilyExportResponse export(UUID familyId, UUID userId) {
    familyAccess.requireActiveMember(familyId, userId);
    Family family = familyService.findFamily(familyId);
    ZoneId zone = ZoneId.of(family.getTimezone());
    Instant now = Instant.now(clock);

    List<Photo> photos = photoRepository.findAllByFamilyIdOrderByTakenAtAsc(familyId);
    Map<UUID, String> folderNames = albumFolderRepository.findAllByFamilyIdOrderByCreatedAtAsc(familyId)
        .stream()
        .collect(Collectors.toMap(AlbumFolder::getId, AlbumFolder::getName));
    Map<UUID, MediaService.Download> downloads =
        mediaService.downloadsOf(photos.stream().map(Photo::getMediaId).toList());
    List<FamilyExportResponse.PhotoItem> items = photos.stream()
        .filter(photo -> downloads.containsKey(photo.getMediaId()))
        .map(photo -> {
          MediaService.Download download = downloads.get(photo.getMediaId());
          String fileName = FILE_TIME.format(photo.getTakenAt().atZone(zone))
              + "_" + photo.getId().toString().substring(0, 8) + "." + download.extension();
          return new FamilyExportResponse.PhotoItem(
              photo.getId(),
              download.url(),
              fileName,
              photo.getTakenAt(),
              photo.getCaption(),
              photo.getPlace(),
              photo.getFolderId() == null ? null : folderNames.get(photo.getFolderId()),
              photo.getUploaderId());
        })
        .toList();
    return new FamilyExportResponse(
        family.getName(),
        now,
        now.plus(storageProperties.downloadUrlTtl()),
        items,
        memoService.getMemos(familyId, userId).memos());
  }

  /**
   * FamilyExportController.photoUrls가 부른다. 이 가족의 사진만 골라 원본 주소를 새로 서명한다.
   * 가족 id를 조건에 같이 넣어 다른 가족의 사진 id를 보내도 주소가 나가지 않게 한다.
   */
  @Transactional(readOnly = true)
  public ExportPhotoUrlsResponse photoUrls(UUID familyId, UUID userId, List<UUID> photoIds) {
    familyAccess.requireActiveMember(familyId, userId);
    List<Photo> photos = photoRepository.findAllByFamilyIdAndIdIn(familyId, photoIds);
    Map<UUID, MediaService.Download> downloads =
        mediaService.downloadsOf(photos.stream().map(Photo::getMediaId).toList());
    List<ExportPhotoUrlsResponse.PhotoUrl> urls = photos.stream()
        .filter(photo -> downloads.containsKey(photo.getMediaId()))
        .map(photo -> new ExportPhotoUrlsResponse.PhotoUrl(photo.getId(), downloads.get(photo.getMediaId()).url()))
        .toList();
    return new ExportPhotoUrlsResponse(Instant.now(clock).plus(storageProperties.downloadUrlTtl()), urls);
  }
}
