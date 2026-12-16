package com.osondoson.server.domain.album;

import com.osondoson.server.domain.album.dto.AlbumSummaryResponse;
import com.osondoson.server.domain.album.dto.CommentRequest;
import com.osondoson.server.domain.album.dto.DailyPhotoMonthResponse;
import com.osondoson.server.domain.album.dto.DailyPhotoRequest;
import com.osondoson.server.domain.album.dto.FolderResponse;
import com.osondoson.server.domain.album.dto.PhotoDetailResponse;
import com.osondoson.server.domain.album.dto.PhotoInput;
import com.osondoson.server.domain.album.dto.PhotoPageResponse;
import com.osondoson.server.domain.album.dto.PhotoResponse;
import com.osondoson.server.domain.album.dto.PhotoThumb;
import com.osondoson.server.domain.album.dto.UpdatePhotoRequest;
import com.osondoson.server.domain.album.dto.UploadPhotosRequest;
import com.osondoson.server.domain.album.entity.AlbumFolder;
import com.osondoson.server.domain.album.entity.DailyPhoto;
import com.osondoson.server.domain.album.entity.Photo;
import com.osondoson.server.domain.album.entity.PhotoComment;
import com.osondoson.server.domain.album.entity.PhotoHeart;
import com.osondoson.server.domain.album.repository.DailyPhotoRepository;
import com.osondoson.server.domain.album.repository.PhotoCommentRepository;
import com.osondoson.server.domain.album.repository.PhotoCommentRepository.PhotoCount;
import com.osondoson.server.domain.album.repository.PhotoHeartRepository;
import com.osondoson.server.domain.album.repository.PhotoRepository;
import com.osondoson.server.domain.family.FamilyAccess;
import com.osondoson.server.domain.family.FamilyService;
import com.osondoson.server.domain.media.MediaErrorCode;
import com.osondoson.server.domain.media.MediaService;
import com.osondoson.server.domain.media.entity.MediaObject;
import com.osondoson.server.domain.notification.Notifier;
import com.osondoson.server.domain.notification.entity.NotificationKind;
import com.osondoson.server.global.error.CustomException;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.YearMonth;
import java.time.format.DateTimeParseException;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Limit;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * 가족 앨범. 사진은 가족 누구나 보고 하트와 댓글을 달고 폴더를 정리할 수 있고,
 * 사진 정보를 고치거나 지우는 것은 올린 사람만 한다.
 */
@Service
@RequiredArgsConstructor
public class AlbumService {

  static final int DEFAULT_PAGE_SIZE = 60;
  static final int MAX_PAGE_SIZE = 200;
  private static final int ONE_YEAR_AGO_LIMIT = 20;
  private static final Instant MIN_TIME = Instant.parse("1900-01-01T00:00:00Z");
  private static final Instant MAX_TIME = Instant.parse("9999-01-01T00:00:00Z");
  private static final UUID MAX_UUID = new UUID(-1L, -1L);
  private static final String CURSOR_SEPARATOR = "_";

  private final PhotoRepository photoRepository;
  private final PhotoHeartRepository photoHeartRepository;
  private final PhotoCommentRepository photoCommentRepository;
  private final DailyPhotoRepository dailyPhotoRepository;
  private final AlbumFolderService albumFolderService;
  private final MediaService mediaService;
  private final FamilyAccess familyAccess;
  private final FamilyService familyService;
  private final Notifier notifier;
  private final Clock clock;
  private final TransactionTemplate transactionTemplate;

  /**
   * AlbumController.getSummary와 오늘의 한 장 고르기, 취소가 부른다.
   * 오늘의 한 장은 지금 구성원 순서(들어온 순서)로, 1년 전 오늘은 가족 시간대의 그날 하루에 찍은 사진 최대 20장.
   * 사진 주소는 오늘의 한 장과 1년 전 사진을 모아 한 번에 서명한다.
   */
  @Transactional(readOnly = true)
  public AlbumSummaryResponse getSummary(UUID familyId, UUID userId) {
    familyAccess.requireActiveMember(familyId, userId);
    ZoneId zone = zoneOf(familyId);
    LocalDate today = LocalDate.ofInstant(Instant.now(clock), zone);

    Map<UUID, UUID> picks = dailyPhotoRepository.findAllByFamilyIdAndDay(familyId, today)
        .stream()
        .collect(Collectors.toMap(DailyPhoto::getUserId, DailyPhoto::getPhotoId));
    LocalDate yearAgo = today.minusYears(1);
    List<Photo> yearAgoPhotos = photoRepository
        .findAllByFamilyIdAndTakenAtGreaterThanEqualAndTakenAtLessThanOrderByTakenAtDesc(
            familyId,
            yearAgo.atStartOfDay(zone).toInstant(),
            yearAgo.plusDays(1).atStartOfDay(zone).toInstant(),
            Limit.of(ONE_YEAR_AGO_LIMIT));
    Map<UUID, Photo> pickedPhotos = photoRepository.findAllByFamilyIdAndIdIn(familyId, picks.values())
        .stream()
        .collect(Collectors.toMap(Photo::getId, Function.identity()));
    Map<UUID, String> urls = mediaService.thumbUrlsOf(
        Stream.concat(pickedPhotos.values().stream(), yearAgoPhotos.stream())
            .map(Photo::getMediaId)
            .collect(Collectors.toSet()));

    List<AlbumSummaryResponse.TodayPick> todayPicks = familyAccess.activeMemberIds(familyId)
        .stream()
        .filter(picks::containsKey)
        .map(memberId -> new AlbumSummaryResponse.TodayPick(
            memberId, thumbOf(pickedPhotos.get(picks.get(memberId)), urls)))
        .toList();
    List<PhotoThumb> yearAgoThumbs = yearAgoPhotos.stream().map(photo -> thumbOf(photo, urls)).toList();
    List<FolderResponse> folders = albumFolderService.folderResponses(familyId);
    List<AlbumSummaryResponse.YearItem> years = photoRepository.countByYear(familyId, zone.getId())
        .stream()
        .map(row -> new AlbumSummaryResponse.YearItem(row.getYear(), row.getCount()))
        .toList();
    return new AlbumSummaryResponse(
        photoRepository.countByFamilyId(familyId),
        today,
        todayPicks,
        folders,
        new AlbumSummaryResponse.OneYearAgo(yearAgo, yearAgoThumbs),
        years);
  }

  /**
   * AlbumController.getPhotos가 부른다. 찍은 때 최신순, year를 주면 가족 시간대로 그해만, folderId를 주면 그 폴더만.
   * 커서 페이지를 쓰는 이유: 오프셋(page=3)은 그 사이 사진이 올라오면 다음 쪽에 같은 사진이 또 나오거나 빠진다.
   * 커서는 "마지막 사진의 찍은 때_id" 문자열이고, limit보다 하나 더 읽어 다음 쪽이 있는지 판단한다.
   */
  @Transactional(readOnly = true)
  public PhotoPageResponse getPhotos(
      UUID familyId, UUID userId, UUID folderId, Integer year, String cursor, Integer size) {
    familyAccess.requireActiveMember(familyId, userId);
    int limit = pageSize(size);
    Instant from = MIN_TIME;
    Instant to = MAX_TIME;
    if (year != null) {
      ZoneId zone = zoneOf(familyId);
      from = LocalDate.of(year, 1, 1).atStartOfDay(zone).toInstant();
      to = LocalDate.of(year + 1, 1, 1).atStartOfDay(zone).toInstant();
    }
    Instant cursorAt = MAX_TIME;
    UUID cursorId = MAX_UUID;
    if (cursor != null && !cursor.isBlank()) {
      String[] parts = cursor.split(CURSOR_SEPARATOR, 2);
      try {
        cursorAt = Instant.parse(parts[0]);
        cursorId = UUID.fromString(parts[1]);
      } catch (DateTimeParseException | IllegalArgumentException | ArrayIndexOutOfBoundsException exception) {
        throw new CustomException(AlbumErrorCode.ALBUM_CURSOR_INVALID);
      }
    }
    List<Photo> photos;
    if (folderId == null) {
      photos = photoRepository.findPage(familyId, from, to, cursorAt, cursorId, limit + 1);
    } else {
      albumFolderService.findFolder(familyId, folderId);
      photos = photoRepository.findPageInFolder(familyId, folderId, from, to, cursorAt, cursorId, limit + 1);
    }
    String nextCursor = null;
    if (photos.size() > limit) {
      photos = photos.subList(0, limit);
      Photo last = photos.getLast();
      nextCursor = last.getTakenAt() + CURSOR_SEPARATOR + last.getId();
    }
    return new PhotoPageResponse(toResponses(photos, userId), nextCursor);
  }

  /** AlbumController.getPhoto가 부른다. */
  @Transactional(readOnly = true)
  public PhotoDetailResponse getPhoto(UUID familyId, UUID userId, UUID photoId) {
    familyAccess.requireActiveMember(familyId, userId);
    return toDetail(findPhoto(familyId, photoId), userId);
  }

  /**
   * AlbumController.upload가 부른다. 앱이 media 올리기로 파일을 다 올린 뒤 부른다(한 번에 30장까지). 올린 순서대로 돌려준다.
   * 이 메서드에 @Transactional을 붙이지 않은 이유: 저장소 HEAD 확인(MediaService.checkUploaded)은 네트워크 호출이라
   * 트랜잭션 밖에서 먼저 하고, DB에 쓰는 부분만 transactionTemplate으로 짧게 묶는다. 그래야 30장 올리기가 DB 연결을 몇 초씩 잡지 않는다.
   */
  public List<PhotoResponse> upload(UUID familyId, UUID userId, UploadPhotosRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    List<UUID> mediaIds = request.photos().stream().map(PhotoInput::mediaId).toList();
    MediaService.UploadCheck check = mediaService.checkUploaded(familyId, userId, mediaIds);
    return transactionTemplate.execute(status -> {
      familyAccess.requireActiveMember(familyId, userId);
      if (request.folderId() != null) {
        albumFolderService.findFolder(familyId, request.folderId());
      }
      List<Photo> photos = createPhotos(familyId, userId, request.folderId(), request.photos(), check);
      return toResponses(photos, userId);
    });
  }

  /**
   * 사진 줄을 만든다. upload와 BucketPhotoService(해냈어요 사진)가 같은 트랜잭션 안에서 부른다.
   * 같은 mediaId를 두 번 보내면 막는다. 찍은 때가 없거나 미래면 지금으로 둔다(폰 시계가 틀린 사진이 앨범 맨 위에 박히지 않게).
   */
  List<Photo> createPhotos(UUID familyId, UUID userId, UUID folderId, List<PhotoInput> inputs) {
    return createPhotos(familyId, userId, folderId, inputs, null);
  }

  /** check가 있으면(upload) 트랜잭션 밖에서 끝낸 저장소 확인을 쓰고, 없으면(버킷 사진 몇 장) 여기서 확인까지 한다. */
  private List<Photo> createPhotos(
      UUID familyId, UUID userId, UUID folderId, List<PhotoInput> inputs, MediaService.UploadCheck check) {
    List<UUID> mediaIds = inputs.stream().map(PhotoInput::mediaId).toList();
    if (mediaIds.stream().distinct().count() != mediaIds.size()) {
      throw new CustomException(MediaErrorCode.MEDIA_ALREADY_USED);
    }
    List<MediaObject> media;
    if (check == null) {
      media = mediaService.attach(familyId, userId, mediaIds);
    } else {
      media = mediaService.attach(familyId, userId, mediaIds, check);
    }
    Instant now = Instant.now(clock);
    List<Photo> photos = IntStream.range(0, inputs.size())
        .mapToObj(index -> {
          PhotoInput input = inputs.get(index);
          Instant takenAt = input.takenAt();
          if (takenAt == null || takenAt.isAfter(now)) {
            takenAt = now;
          }
          return Photo.upload(
              familyId, userId, media.get(index).getId(), folderId,
              takenAt, blankToNull(input.caption()), blankToNull(input.place()), now);
        })
        .toList();
    return photoRepository.saveAll(photos);
  }

  /** AlbumController.update가 부른다. 올린 사람만 고친다. */
  @Transactional
  public PhotoDetailResponse update(UUID familyId, UUID userId, UUID photoId, UpdatePhotoRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    Photo photo = findOwnPhoto(familyId, userId, photoId);
    Instant takenAt = request.takenAt();
    Instant now = Instant.now(clock);
    if (takenAt.isAfter(now)) {
      takenAt = now;
    }
    photo.update(takenAt, blankToNull(request.caption()), blankToNull(request.place()));
    return toDetail(photo, userId);
  }

  /**
   * AlbumController.delete가 부른다. 올린 사람만 지운다.
   * 하트, 댓글, 오늘의 한 장, 버킷 연결은 FK의 ON DELETE CASCADE로 같이 지워진다. 사진 줄을 flush한 뒤 파일 줄을 지우는 이유: photo.media_id 외래 키 순서 때문이다.
   */
  @Transactional
  public void delete(UUID familyId, UUID userId, UUID photoId) {
    familyAccess.requireActiveMember(familyId, userId);
    Photo photo = findOwnPhoto(familyId, userId, photoId);
    photoRepository.delete(photo);
    photoRepository.flush();
    mediaService.delete(photo.getMediaId());
  }

  /** AlbumController.addHeart가 부른다. */
  @Transactional
  public PhotoDetailResponse addHeart(UUID familyId, UUID userId, UUID photoId) {
    familyAccess.requireActiveMember(familyId, userId);
    Photo photo = findPhoto(familyId, photoId);
    photoHeartRepository.insertIfAbsent(photo.getId(), userId, Instant.now(clock));
    return toDetail(photo, userId);
  }

  /** AlbumController.removeHeart가 부른다. */
  @Transactional
  public PhotoDetailResponse removeHeart(UUID familyId, UUID userId, UUID photoId) {
    familyAccess.requireActiveMember(familyId, userId);
    Photo photo = findPhoto(familyId, photoId);
    photoHeartRepository.deleteMine(photo.getId(), userId);
    return toDetail(photo, userId);
  }

  /** AlbumController.addComment가 부른다. */
  @Transactional
  public PhotoDetailResponse addComment(UUID familyId, UUID userId, UUID photoId, CommentRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    Photo photo = findPhoto(familyId, photoId);
    photoCommentRepository.save(PhotoComment.write(photo.getId(), userId, request.body().strip(), Instant.now(clock)));
    return toDetail(photo, userId);
  }

  /** AlbumController.deleteComment가 부른다. 쓴 사람만 지운다. */
  @Transactional
  public void deleteComment(UUID familyId, UUID userId, UUID photoId, UUID commentId) {
    familyAccess.requireActiveMember(familyId, userId);
    Photo photo = findPhoto(familyId, photoId);
    PhotoComment comment = photoCommentRepository.findByIdAndPhotoId(commentId, photo.getId())
        .orElseThrow(() -> new CustomException(AlbumErrorCode.COMMENT_NOT_FOUND));
    if (!comment.isWrittenBy(userId)) {
      throw new CustomException(AlbumErrorCode.NOT_COMMENT_AUTHOR);
    }
    photoCommentRepository.delete(comment);
  }

  /**
   * GET .../album/daily가 부른다. 오늘의 한 장 모음을 한 달씩, 최근 날부터. month가 없으면 이번 달(가족 시간대).
   * 나간 구성원이 고른 사진도 그대로 보여 준다(가족의 기록이라). 지운 사진은 빠진다.
   */
  @Transactional(readOnly = true)
  public DailyPhotoMonthResponse getDailyMonth(UUID familyId, UUID userId, YearMonth month) {
    familyAccess.requireActiveMember(familyId, userId);
    YearMonth target = month;
    if (target == null) {
      target = YearMonth.from(LocalDate.ofInstant(Instant.now(clock), zoneOf(familyId)));
    }
    List<DailyPhoto> picks = dailyPhotoRepository.findAllByFamilyIdAndDayBetweenOrderByDayDesc(
        familyId, target.atDay(1), target.atEndOfMonth());
    Map<UUID, Photo> photos = photoRepository.findAllByFamilyIdAndIdIn(
            familyId, picks.stream().map(DailyPhoto::getPhotoId).collect(Collectors.toSet()))
        .stream()
        .collect(Collectors.toMap(Photo::getId, Function.identity()));
    Map<UUID, String> urls = mediaService.thumbUrlsOf(
        photos.values().stream().map(Photo::getMediaId).collect(Collectors.toSet()));
    Map<LocalDate, List<DailyPhotoMonthResponse.Pick>> byDay = picks.stream()
        .filter(pick -> photos.containsKey(pick.getPhotoId()))
        .collect(Collectors.groupingBy(
            DailyPhoto::getDay,
            LinkedHashMap::new,
            Collectors.mapping(
                pick -> new DailyPhotoMonthResponse.Pick(
                    pick.getUserId(), thumbOf(photos.get(pick.getPhotoId()), urls)),
                Collectors.toList())));
    List<DailyPhotoMonthResponse.Day> days = byDay.entrySet().stream()
        .map(entry -> new DailyPhotoMonthResponse.Day(entry.getKey(), entry.getValue()))
        .toList();
    return new DailyPhotoMonthResponse(target, days);
  }

  /**
   * AlbumController.pickToday가 부른다. 가족 사진 중 아무거나 고를 수 있고, 다시 고르면 바뀐다.
   * 그날 처음 고를 때만 알림을 보낸다(바꿀 때마다 알림이 가면 가족이 귀찮다).
   */
  @Transactional
  public AlbumSummaryResponse pickToday(UUID familyId, UUID userId, DailyPhotoRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    Photo photo = findPhoto(familyId, request.photoId());
    LocalDate today = LocalDate.ofInstant(Instant.now(clock), zoneOf(familyId));
    boolean firstPick = dailyPhotoRepository.findAllByFamilyIdAndDay(familyId, today)
        .stream()
        .noneMatch(daily -> daily.getUserId().equals(userId));
    dailyPhotoRepository.upsert(familyId, userId, today, photo.getId());
    if (firstPick) {
      notifier.toOthers(familyId, new Notifier.Notice(
          NotificationKind.PHOTO, userId, photo.getId().toString(), "{actor} 오늘의 한 장을 골랐어요",
          photo.getCaption()));
    }
    return getSummary(familyId, userId);
  }

  /** AlbumController.unpickToday가 부른다. */
  @Transactional
  public AlbumSummaryResponse unpickToday(UUID familyId, UUID userId) {
    familyAccess.requireActiveMember(familyId, userId);
    LocalDate today = LocalDate.ofInstant(Instant.now(clock), zoneOf(familyId));
    dailyPhotoRepository.deleteMine(familyId, userId, today);
    return getSummary(familyId, userId);
  }

  /** 이 가족의 사진. 없으면 PHOTO_NOT_FOUND. */
  Photo findPhoto(UUID familyId, UUID photoId) {
    return photoRepository.findByIdAndFamilyId(photoId, familyId)
        .orElseThrow(() -> new CustomException(AlbumErrorCode.PHOTO_NOT_FOUND));
  }

  /** 내가 올린 사진만. 아니면 NOT_PHOTO_UPLOADER(403). */
  private Photo findOwnPhoto(UUID familyId, UUID userId, UUID photoId) {
    Photo photo = findPhoto(familyId, photoId);
    if (!photo.isUploadedBy(userId)) {
      throw new CustomException(AlbumErrorCode.NOT_PHOTO_UPLOADER);
    }
    return photo;
  }

  /** 사진 상세 응답. 목록 응답에 하트 누른 사람과 댓글 본문을 더한다. */
  private PhotoDetailResponse toDetail(Photo photo, UUID viewerId) {
    PhotoResponse response = toResponses(List.of(photo), viewerId).getFirst();
    List<UUID> heartIds = photoHeartRepository.findAllByPhotoIdInOrderByCreatedAtAsc(List.of(photo.getId()))
        .stream()
        .map(PhotoHeart::getUserId)
        .toList();
    List<PhotoDetailResponse.CommentResponse> comments = photoCommentRepository
        .findAllByPhotoIdOrderByCreatedAtAsc(photo.getId())
        .stream()
        .map(comment -> new PhotoDetailResponse.CommentResponse(
            comment.getId(), comment.getAuthorId(), comment.getBody(), comment.getCreatedAt(),
            comment.isWrittenBy(viewerId)))
        .toList();
    return new PhotoDetailResponse(response, heartIds, comments);
  }

  /** 사진 여러 장의 응답. 하트, 댓글 수, 원본 주소, 작은 사진 주소를 각각 한 번씩만 구해서 붙인다(사진 수만큼 쿼리가 나가지 않게). */
  private List<PhotoResponse> toResponses(List<Photo> photos, UUID viewerId) {
    List<UUID> ids = photos.stream().map(Photo::getId).toList();
    Map<UUID, List<UUID>> hearts = photoHeartRepository.findAllByPhotoIdInOrderByCreatedAtAsc(ids)
        .stream()
        .collect(Collectors.groupingBy(
            PhotoHeart::getPhotoId, Collectors.mapping(PhotoHeart::getUserId, Collectors.toList())));
    Map<UUID, Long> commentCounts = photoCommentRepository.countByPhoto(ids)
        .stream()
        .collect(Collectors.toMap(PhotoCount::getPhotoId, PhotoCount::getCount));
    List<UUID> mediaIds = photos.stream().map(Photo::getMediaId).toList();
    Map<UUID, String> urls = mediaService.urlsOf(mediaIds);
    Map<UUID, String> thumbUrls = mediaService.thumbUrlsOf(mediaIds);
    return photos.stream()
        .map(photo -> {
          List<UUID> photoHearts = hearts.getOrDefault(photo.getId(), List.of());
          return new PhotoResponse(
              photo.getId(),
              urls.get(photo.getMediaId()),
              thumbUrls.get(photo.getMediaId()),
              photo.getUploaderId(),
              photo.getTakenAt(),
              photo.getCaption(),
              photo.getPlace(),
              photo.getFolderId(),
              photoHearts.size(),
              photoHearts.contains(viewerId),
              commentCounts.getOrDefault(photo.getId(), 0L),
              photo.isUploadedBy(viewerId));
        })
        .toList();
  }

  /** 사진만 보여 주는 곳(첫 화면, 버킷)에 쓰는 작은 응답. urls는 media id별 주소다. */
  static PhotoThumb thumbOf(Photo photo, Map<UUID, String> urls) {
    return new PhotoThumb(photo.getId(), urls.get(photo.getMediaId()), photo.getTakenAt());
  }

  private ZoneId zoneOf(UUID familyId) {
    return ZoneId.of(familyService.findFamily(familyId).getTimezone());
  }

  /** 한 쪽 크기. 없으면 60, 최대 200. */
  private static int pageSize(Integer size) {
    if (size == null || size < 1) {
      return DEFAULT_PAGE_SIZE;
    }
    return Math.min(size, MAX_PAGE_SIZE);
  }

  /** 빈 문자열은 null로 저장한다. */
  static String blankToNull(String value) {
    if (value == null || value.isBlank()) {
      return null;
    }
    return value.strip();
  }
}
