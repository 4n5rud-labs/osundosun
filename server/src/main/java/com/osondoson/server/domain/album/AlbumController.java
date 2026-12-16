package com.osondoson.server.domain.album;

import com.osondoson.server.domain.album.dto.AlbumSummaryResponse;
import com.osondoson.server.domain.album.dto.DailyPhotoMonthResponse;
import com.osondoson.server.domain.album.dto.CommentRequest;
import com.osondoson.server.domain.album.dto.DailyPhotoRequest;
import com.osondoson.server.domain.album.dto.FolderListResponse;
import com.osondoson.server.domain.album.dto.FolderRequest;
import com.osondoson.server.domain.album.dto.FolderResponse;
import com.osondoson.server.domain.album.dto.MovePhotosRequest;
import com.osondoson.server.domain.album.dto.PhotoDetailResponse;
import com.osondoson.server.domain.album.dto.PhotoPageResponse;
import com.osondoson.server.domain.album.dto.PhotoResponse;
import com.osondoson.server.domain.album.dto.UpdatePhotoRequest;
import com.osondoson.server.domain.album.dto.UploadPhotosRequest;
import com.osondoson.server.global.security.CurrentUserId;
import jakarta.validation.Valid;
import java.util.List;
import com.osondoson.server.global.error.CommonErrorCode;
import com.osondoson.server.global.error.CustomException;
import java.time.YearMonth;
import java.time.format.DateTimeParseException;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 가족 앨범 API. 앨범 첫 화면과 오늘의 한 장은 /album, 사진은 /photos, 폴더는 /album/folders 아래에 둔다. */
@RestController
@RequestMapping("/api/v1/families/{familyId}")
@RequiredArgsConstructor
public class AlbumController {

  private final AlbumService albumService;
  private final AlbumFolderService albumFolderService;

  /** GET .../album. 앨범 첫 화면(사진 수, 오늘의 한 장, 폴더, 1년 전 오늘, 연도별 수)을 한 번에 돌려준다. 앱이 요청을 여러 번 보내지 않게 하려는 것이다. */
  @GetMapping("/album")
  public AlbumSummaryResponse getSummary(@CurrentUserId UUID userId, @PathVariable UUID familyId) {
    return albumService.getSummary(familyId, userId);
  }

  /** month는 2026-11 꼴. 없으면 이번 달. */
  @GetMapping("/album/daily")
  public DailyPhotoMonthResponse getDailyMonth(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @RequestParam(required = false) String month) {
    return albumService.getDailyMonth(familyId, userId, parseMonth(month));
  }

  /** PUT .../album/today. 오늘의 한 장을 고르거나 바꾸고 갱신된 앨범 첫 화면을 돌려준다. */
  @PutMapping("/album/today")
  public AlbumSummaryResponse pickToday(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @Valid @RequestBody DailyPhotoRequest request) {
    return albumService.pickToday(familyId, userId, request);
  }

  /** DELETE .../album/today. 오늘의 한 장을 취소한다. */
  @DeleteMapping("/album/today")
  public AlbumSummaryResponse unpickToday(@CurrentUserId UUID userId, @PathVariable UUID familyId) {
    return albumService.unpickToday(familyId, userId);
  }

  /** GET .../photos?folderId=&year=&cursor=&size=. 찍은 때 최신순 한 쪽. 다음 쪽은 응답의 nextCursor를 그대로 보낸다. */
  @GetMapping("/photos")
  public PhotoPageResponse getPhotos(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @RequestParam(required = false) UUID folderId,
      @RequestParam(required = false) Integer year,
      @RequestParam(required = false) String cursor,
      @RequestParam(required = false) Integer size) {
    return albumService.getPhotos(familyId, userId, folderId, year, cursor, size);
  }

  /** POST .../photos. 미리 올린 파일(mediaId)을 앨범 사진으로 만든다. 201과 만든 사진들을 돌려준다. */
  @PostMapping("/photos")
  @ResponseStatus(HttpStatus.CREATED)
  public List<PhotoResponse> upload(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @Valid @RequestBody UploadPhotosRequest request) {
    return albumService.upload(familyId, userId, request);
  }

  /** PUT .../photos/folder. 여러 장을 폴더로 옮긴다. 경로가 /photos/{id}와 겹치지 않게 /folder를 따로 둔다. */
  @PutMapping("/photos/folder")
  public FolderListResponse movePhotos(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @Valid @RequestBody MovePhotosRequest request) {
    return albumFolderService.movePhotos(familyId, userId, request);
  }

  /** GET .../photos/{id}. 사진 상세(하트 누른 사람, 댓글). */
  @GetMapping("/photos/{photoId}")
  public PhotoDetailResponse getPhoto(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID photoId) {
    return albumService.getPhoto(familyId, userId, photoId);
  }

  /** PUT .../photos/{id}. 올린 사람이 찍은 때, 한마디, 장소를 고친다. */
  @PutMapping("/photos/{photoId}")
  public PhotoDetailResponse update(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @PathVariable UUID photoId,
      @Valid @RequestBody UpdatePhotoRequest request) {
    return albumService.update(familyId, userId, photoId, request);
  }

  /** DELETE .../photos/{id}. 올린 사람이 지운다. 204. */
  @DeleteMapping("/photos/{photoId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID photoId) {
    albumService.delete(familyId, userId, photoId);
  }

  /** PUT .../photos/{id}/heart. 하트를 누른다. */
  @PutMapping("/photos/{photoId}/heart")
  public PhotoDetailResponse addHeart(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID photoId) {
    return albumService.addHeart(familyId, userId, photoId);
  }

  /** DELETE .../photos/{id}/heart. 하트를 뺀다. 갱신된 상세를 돌려주므로 200이다. */
  @DeleteMapping("/photos/{photoId}/heart")
  public PhotoDetailResponse removeHeart(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID photoId) {
    return albumService.removeHeart(familyId, userId, photoId);
  }

  /** POST .../photos/{id}/comments. 댓글을 쓴다. 201. */
  @PostMapping("/photos/{photoId}/comments")
  @ResponseStatus(HttpStatus.CREATED)
  public PhotoDetailResponse addComment(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @PathVariable UUID photoId,
      @Valid @RequestBody CommentRequest request) {
    return albumService.addComment(familyId, userId, photoId, request);
  }

  /** DELETE .../photos/{id}/comments/{commentId}. 쓴 사람이 지운다. 204. */
  @DeleteMapping("/photos/{photoId}/comments/{commentId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void deleteComment(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @PathVariable UUID photoId,
      @PathVariable UUID commentId) {
    albumService.deleteComment(familyId, userId, photoId, commentId);
  }

  /** GET .../album/folders. */
  @GetMapping("/album/folders")
  public FolderListResponse getFolders(@CurrentUserId UUID userId, @PathVariable UUID familyId) {
    return albumFolderService.getFolders(familyId, userId);
  }

  /** POST .../album/folders. 201. */
  @PostMapping("/album/folders")
  @ResponseStatus(HttpStatus.CREATED)
  public FolderResponse createFolder(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @Valid @RequestBody FolderRequest request) {
    return albumFolderService.create(familyId, userId, request);
  }

  /** PUT .../album/folders/{id}. 이름을 바꾼다. */
  @PutMapping("/album/folders/{folderId}")
  public FolderResponse renameFolder(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @PathVariable UUID folderId,
      @Valid @RequestBody FolderRequest request) {
    return albumFolderService.rename(familyId, userId, folderId, request);
  }

  /** DELETE .../album/folders/{id}. 사진은 남는다. 204. */
  @DeleteMapping("/album/folders/{folderId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void deleteFolder(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID folderId) {
    albumFolderService.delete(familyId, userId, folderId);
  }

  /**
   * "2026-11"을 YearMonth로. 비었으면 null(서비스가 이번 달로 정한다), 형식이 틀리면 INVALID_INPUT(400).
   * @RequestParam YearMonth로 바로 받지 않은 이유: 비어 있는 값을 허용하면서 형식 오류를 우리 에러 코드로 돌려주려는 것이다.
   */
  private static YearMonth parseMonth(String month) {
    if (month == null || month.isBlank()) {
      return null;
    }
    try {
      return YearMonth.parse(month);
    } catch (DateTimeParseException e) {
      throw new CustomException(CommonErrorCode.INVALID_INPUT);
    }
  }
}
