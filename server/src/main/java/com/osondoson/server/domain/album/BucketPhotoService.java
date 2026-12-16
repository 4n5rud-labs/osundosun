package com.osondoson.server.domain.album;

import com.osondoson.server.domain.album.dto.PhotoInput;
import com.osondoson.server.domain.album.dto.PhotoThumb;
import com.osondoson.server.domain.album.entity.AlbumFolder;
import com.osondoson.server.domain.album.entity.BucketPhoto;
import com.osondoson.server.domain.album.entity.Photo;
import com.osondoson.server.domain.album.repository.BucketPhotoRepository;
import com.osondoson.server.domain.album.repository.PhotoRepository;
import com.osondoson.server.domain.media.MediaService;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 버킷 해냈어요 사진. 사진은 앨범의 버킷리스트 폴더에 들어가서 앨범에서도 보이고, 하트와 댓글도 앨범 것을 쓴다.
 * 버킷 도메인은 이 서비스만 부른다.
 */
@Service
@RequiredArgsConstructor
public class BucketPhotoService {

  private final AlbumService albumService;
  private final AlbumFolderService albumFolderService;
  private final BucketPhotoRepository bucketPhotoRepository;
  private final PhotoRepository photoRepository;
  private final MediaService mediaService;

  /** BucketService.complete가 부른다. 사진을 앨범의 버킷리스트 폴더에 올리고(없으면 폴더를 만든다), 버킷과 올린 순서대로 잇는다. */
  @Transactional
  public void addPhotos(
      UUID familyId, UUID userId, UUID bucketItemId, String caption, Instant takenAt, List<UUID> mediaIds) {
    if (mediaIds.isEmpty()) {
      return;
    }
    AlbumFolder folder = albumFolderService.bucketFolder(familyId, userId);
    List<PhotoInput> inputs = mediaIds.stream()
        .map(mediaId -> new PhotoInput(mediaId, takenAt, caption, null))
        .toList();
    List<Photo> photos = albumService.createPhotos(familyId, userId, folder.getId(), inputs);
    List<BucketPhoto> links = IntStream.range(0, photos.size())
        .mapToObj(index -> BucketPhoto.of(bucketItemId, photos.get(index).getId(), index))
        .toList();
    bucketPhotoRepository.saveAll(links);
  }

  /** BucketService.toResponses가 부른다. 버킷마다 사진, 올린 순서대로. 앨범에서 지운 사진은 빠진다(연결 줄은 CASCADE로 이미 지워지지만 안전하게 한 번 더 거른다). */
  @Transactional(readOnly = true)
  public Map<UUID, List<PhotoThumb>> photosOf(Collection<UUID> bucketItemIds) {
    List<BucketPhoto> links = bucketPhotoRepository.findAllByBucketItemIdInOrderBySortOrderAsc(bucketItemIds);
    if (links.isEmpty()) {
      return Map.of();
    }
    Map<UUID, Photo> photos = photoRepository.findAllById(links.stream().map(BucketPhoto::getPhotoId).toList())
        .stream()
        .collect(Collectors.toMap(Photo::getId, Function.identity()));
    Map<UUID, String> urls = mediaService.thumbUrlsOf(photos.values().stream().map(Photo::getMediaId).toList());
    return links.stream()
        .filter(link -> photos.containsKey(link.getPhotoId()))
        .collect(Collectors.groupingBy(
            BucketPhoto::getBucketItemId,
            Collectors.mapping(link -> AlbumService.thumbOf(photos.get(link.getPhotoId()), urls), Collectors.toList())));
  }
}
