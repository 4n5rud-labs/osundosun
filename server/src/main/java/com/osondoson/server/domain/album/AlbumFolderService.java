package com.osondoson.server.domain.album;

import com.osondoson.server.domain.album.dto.FolderListResponse;
import com.osondoson.server.domain.album.dto.FolderRequest;
import com.osondoson.server.domain.album.dto.FolderResponse;
import com.osondoson.server.domain.album.dto.MovePhotosRequest;
import com.osondoson.server.domain.album.entity.AlbumFolder;
import com.osondoson.server.domain.album.entity.FolderKind;
import com.osondoson.server.domain.album.repository.AlbumFolderRepository;
import com.osondoson.server.domain.album.repository.PhotoRepository;
import com.osondoson.server.domain.album.repository.PhotoRepository.FolderStat;
import com.osondoson.server.domain.family.FamilyAccess;
import com.osondoson.server.domain.media.MediaService;
import com.osondoson.server.global.error.CustomException;
import java.time.Clock;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 폴더는 가족 누구나 만들고 이름을 바꾸고 지울 수 있다. 지워도 사진은 앨범에 남는다. */
@Service
@RequiredArgsConstructor
public class AlbumFolderService {

  private final AlbumFolderRepository albumFolderRepository;
  private final PhotoRepository photoRepository;
  private final MediaService mediaService;
  private final FamilyAccess familyAccess;
  private final Clock clock;

  /** AlbumController.getFolders가 부른다. 폴더 고르기 시트에 쓴다. */
  @Transactional(readOnly = true)
  public FolderListResponse getFolders(UUID familyId, UUID userId) {
    familyAccess.requireActiveMember(familyId, userId);
    return new FolderListResponse(folderResponses(familyId));
  }

  /** 새 폴더. 갓 만든 폴더는 비어 있어서 통계 쿼리를 돌리지 않고 0장으로 돌려준다. */
  @Transactional
  public FolderResponse create(UUID familyId, UUID userId, FolderRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    AlbumFolder folder = albumFolderRepository.save(
        AlbumFolder.normal(familyId, userId, request.name().strip(), Instant.now(clock)));
    return new FolderResponse(folder.getId(), folder.getName(), folder.getKind(), 0, null);
  }

  /** 폴더 이름을 바꾼다. 버킷 폴더는 BUCKET_FOLDER_LOCKED(바꾸면 버킷 사진이 어디 있는지 알기 어려워진다). */
  @Transactional
  public FolderResponse rename(UUID familyId, UUID userId, UUID folderId, FolderRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    AlbumFolder folder = findEditableFolder(familyId, folderId);
    folder.rename(request.name().strip());
    return folderResponses(familyId).stream()
        .filter(response -> response.id().equals(folderId))
        .findFirst()
        .orElseThrow();
  }

  /** 폴더를 지운다. 안에 있던 사진은 FK의 ON DELETE SET NULL로 폴더 없이 앨범에 남는다. 버킷 폴더는 지울 수 없다. */
  @Transactional
  public void delete(UUID familyId, UUID userId, UUID folderId) {
    familyAccess.requireActiveMember(familyId, userId);
    albumFolderRepository.delete(findEditableFolder(familyId, folderId));
  }

  /**
   * PUT .../photos/folder에서 부른다. 여러 장을 한 폴더로 옮기거나(folderId) 폴더에서 뺀다(null). 바뀐 폴더 목록(사진 수, 표지)을 돌려준다.
   * 가족 사진이 아닌 id가 하나라도 섞이면 하나도 옮기지 않는다(일부만 옮겨지면 앱 화면과 어긋난다).
   */
  @Transactional
  public FolderListResponse movePhotos(UUID familyId, UUID userId, MovePhotosRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    if (request.folderId() != null) {
      findFolder(familyId, request.folderId());
    }
    List<UUID> photoIds = request.photoIds().stream().distinct().toList();
    if (photoRepository.findAllByFamilyIdAndIdIn(familyId, photoIds).size() != photoIds.size()) {
      throw new CustomException(AlbumErrorCode.PHOTO_NOT_FOUND);
    }
    photoRepository.moveToFolder(familyId, photoIds, request.folderId());
    return new FolderListResponse(folderResponses(familyId));
  }

  /** 버킷 폴더를 찾거나 만든다. 동시에 불려도 ON CONFLICT DO NOTHING으로 하나만 생긴다. */
  @Transactional
  public AlbumFolder bucketFolder(UUID familyId, UUID userId) {
    albumFolderRepository.insertBucketFolderIfAbsent(
        familyId, AlbumFolder.BUCKET_FOLDER_NAME, userId, Instant.now(clock));
    return albumFolderRepository.findByFamilyIdAndKind(familyId, FolderKind.BUCKET).orElseThrow();
  }

  /** 이 가족의 폴더. 없으면 FOLDER_NOT_FOUND. AlbumService도 쓴다(같은 패키지). */
  AlbumFolder findFolder(UUID familyId, UUID folderId) {
    return albumFolderRepository.findByIdAndFamilyId(folderId, familyId)
        .orElseThrow(() -> new CustomException(AlbumErrorCode.FOLDER_NOT_FOUND));
  }

  /** 폴더 목록 응답. 폴더마다 사진 수와 표지를 쿼리 하나(folderStats)로 구하고 표지 주소는 한 번에 서명한다. 만든 순서이고 버킷 폴더도 만든 때에 맞춰 섞인다. */
  List<FolderResponse> folderResponses(UUID familyId) {
    List<AlbumFolder> folders = albumFolderRepository.findAllByFamilyIdOrderByCreatedAtAsc(familyId);
    Map<UUID, FolderStat> stats = photoRepository.folderStats(familyId)
        .stream()
        .collect(Collectors.toMap(FolderStat::getFolderId, Function.identity()));
    Map<UUID, String> coverUrls = mediaService.thumbUrlsOf(
        stats.values().stream().map(FolderStat::getCoverMediaId).toList());
    return folders.stream()
        .map(folder -> {
          FolderStat stat = stats.get(folder.getId());
          if (stat == null) {
            return new FolderResponse(folder.getId(), folder.getName(), folder.getKind(), 0, null);
          }
          return new FolderResponse(
              folder.getId(), folder.getName(), folder.getKind(), stat.getCount(),
              coverUrls.get(stat.getCoverMediaId()));
        })
        .toList();
  }

  /** 이름 바꾸기와 지우기가 되는 폴더. 버킷 폴더면 막는다. */
  private AlbumFolder findEditableFolder(UUID familyId, UUID folderId) {
    AlbumFolder folder = findFolder(familyId, folderId);
    if (folder.isBucket()) {
      throw new CustomException(AlbumErrorCode.BUCKET_FOLDER_LOCKED);
    }
    return folder;
  }
}
