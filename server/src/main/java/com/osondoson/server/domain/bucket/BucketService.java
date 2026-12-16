package com.osondoson.server.domain.bucket;

import com.osondoson.server.domain.album.BucketPhotoService;
import com.osondoson.server.domain.album.dto.PhotoThumb;
import com.osondoson.server.domain.bucket.dto.BucketListResponse;
import com.osondoson.server.domain.bucket.dto.BucketRequest;
import com.osondoson.server.domain.bucket.dto.BucketResponse;
import com.osondoson.server.domain.bucket.dto.CommentRequest;
import com.osondoson.server.domain.bucket.dto.CompleteBucketRequest;
import com.osondoson.server.domain.bucket.entity.BucketComment;
import com.osondoson.server.domain.bucket.entity.BucketItem;
import com.osondoson.server.domain.bucket.entity.BucketMeToo;
import com.osondoson.server.domain.bucket.entity.BucketParticipant;
import com.osondoson.server.domain.bucket.repository.BucketCommentRepository;
import com.osondoson.server.domain.bucket.repository.BucketItemRepository;
import com.osondoson.server.domain.bucket.repository.BucketMeTooRepository;
import com.osondoson.server.domain.bucket.repository.BucketParticipantRepository;
import com.osondoson.server.domain.family.FamilyAccess;
import com.osondoson.server.domain.family.FamilyService;
import com.osondoson.server.global.error.CustomException;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 가족 버킷리스트. 함께할 사람, 나도, 한마디는 하위 테이블에 두고 응답을 만들 때 한 번에 모아 붙인다.
 * 해냈어요 사진은 album 도메인의 BucketPhotoService가 앨범 사진으로 올린다(앨범에서도 보여야 해서).
 */
@Service
@RequiredArgsConstructor
public class BucketService {

  private static final Comparator<BucketItem> LIST_ORDER = Comparator
      .comparing(BucketItem::isDone)
      .thenComparing(BucketItem::getDoneOn, Comparator.nullsFirst(Comparator.reverseOrder()))
      .thenComparing(BucketItem::getCreatedAt, Comparator.reverseOrder());

  private final BucketItemRepository bucketItemRepository;
  private final BucketParticipantRepository bucketParticipantRepository;
  private final BucketMeTooRepository bucketMeTooRepository;
  private final BucketCommentRepository bucketCommentRepository;
  private final FamilyAccess familyAccess;
  private final FamilyService familyService;
  private final BucketPhotoService bucketPhotoService;
  private final Clock clock;

  /** BucketController.getItems가 부른다. 정렬: 하고 싶어요(최근 올린 순), 그다음 해냈어요(최근 해낸 순). */
  @Transactional(readOnly = true)
  public BucketListResponse getItems(UUID familyId, UUID userId) {
    familyAccess.requireActiveMember(familyId, userId);
    List<BucketItem> items = bucketItemRepository.findAllByFamilyIdOrderByCreatedAtDesc(familyId)
        .stream()
        .sorted(LIST_ORDER)
        .toList();
    return new BucketListResponse(toResponses(items, userId));
  }

  /** BucketController.getItem이 부른다. */
  @Transactional(readOnly = true)
  public BucketResponse getItem(UUID familyId, UUID userId, UUID bucketId) {
    familyAccess.requireActiveMember(familyId, userId);
    return toResponse(findItem(familyId, bucketId), userId);
  }

  /** BucketController.create가 부른다. 함께할 사람은 지금 구성원이어야 한다. 올린 사람은 자동으로 "나도"에 들어간다. */
  @Transactional
  public BucketResponse create(UUID familyId, UUID userId, BucketRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    List<UUID> withIds = requireActiveMembers(familyId, request.withIds());
    Instant now = Instant.now(clock);
    BucketItem item = bucketItemRepository.save(BucketItem.propose(
        familyId, userId, request.title().strip(), request.when(), blankToNull(request.whenNote()), now));
    saveParticipants(item.getId(), withIds);
    bucketMeTooRepository.insertIfAbsent(item.getId(), userId, now);
    return toResponse(item, userId);
  }

  /** BucketController.update가 부른다. 함께할 사람은 지우고 다시 넣는다. 지운 뒤 엔티티를 다시 읽는 이유는 deleteAllByBucketItemId가 영속성 컨텍스트를 비우기 때문이다. */
  @Transactional
  public BucketResponse update(UUID familyId, UUID userId, UUID bucketId, BucketRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    BucketItem item = findOwnItem(familyId, userId, bucketId);
    if (item.isDone()) {
      throw new CustomException(BucketErrorCode.BUCKET_ALREADY_DONE);
    }
    List<UUID> withIds = requireActiveMembers(familyId, request.withIds());
    item.update(request.title().strip(), request.when(), blankToNull(request.whenNote()), Instant.now(clock));
    bucketParticipantRepository.deleteAllByBucketItemId(item.getId());
    saveParticipants(item.getId(), withIds);
    return toResponse(findItem(familyId, bucketId), userId);
  }

  /**
   * BucketController.delete가 부른다. 나도, 한마디, 함께할 사람, 해낸 사진 연결은 DB의 ON DELETE CASCADE로 같이 지워진다.
   * 해낸 사진 자체는 앨범 사진이라 남는다(가족 추억이라 버킷을 지워도 앨범에서는 지우지 않는다).
   */
  @Transactional
  public void delete(UUID familyId, UUID userId, UUID bucketId) {
    familyAccess.requireActiveMember(familyId, userId);
    bucketItemRepository.delete(findOwnItem(familyId, userId, bucketId));
  }

  /** BucketController.addMeToo가 부른다. ON CONFLICT DO NOTHING이라 이미 눌렀어도 에러가 없다. */
  @Transactional
  public BucketResponse addMeToo(UUID familyId, UUID userId, UUID bucketId) {
    familyAccess.requireActiveMember(familyId, userId);
    BucketItem item = findItem(familyId, bucketId);
    bucketMeTooRepository.insertIfAbsent(item.getId(), userId, Instant.now(clock));
    return toResponse(item, userId);
  }

  /** BucketController.removeMeToo가 부른다. */
  @Transactional
  public BucketResponse removeMeToo(UUID familyId, UUID userId, UUID bucketId) {
    familyAccess.requireActiveMember(familyId, userId);
    BucketItem item = findItem(familyId, bucketId);
    bucketMeTooRepository.deleteByBucketItemIdAndUserId(item.getId(), userId);
    return toResponse(item, userId);
  }

  /** BucketController.complete가 부른다. 해냈어요는 가족 누구나 누를 수 있다. 해낸 날은 가족 시간대로 오늘까지만 받는다. */
  @Transactional
  public BucketResponse complete(UUID familyId, UUID userId, UUID bucketId, CompleteBucketRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    BucketItem item = findItem(familyId, bucketId);
    if (item.isDone()) {
      throw new CustomException(BucketErrorCode.BUCKET_ALREADY_DONE);
    }
    Instant now = Instant.now(clock);
    ZoneId zone = ZoneId.of(familyService.findFamily(familyId).getTimezone());
    LocalDate today = LocalDate.ofInstant(now, zone);
    if (request.doneOn().isAfter(today)) {
      throw new CustomException(BucketErrorCode.BUCKET_DONE_DATE_INVALID);
    }
    item.complete(userId, request.doneOn(), blankToNull(request.note()), now);
    // 사진의 찍은 시각: 오늘 해냈으면 지금, 지난 날이면 그날 정오(가족 시간대)로 둔다.
    // 앨범이 찍은 날로 묶이므로, 지난 날 해낸 사진이 오늘 칸에 들어가지 않게 하려는 것이다. 정오는 시간대가 조금 어긋나도 날짜가 바뀌지 않는 값이다.
    Instant takenAt = now;
    if (request.doneOn().isBefore(today)) {
      takenAt = request.doneOn().atTime(12, 0).atZone(zone).toInstant();
    }
    bucketPhotoService.addPhotos(
        familyId, userId, item.getId(), item.getTitle(), takenAt, request.photoMediaIdsOrEmpty());
    return toResponse(item, userId);
  }

  /** BucketController.addComment가 부른다. */
  @Transactional
  public BucketResponse addComment(UUID familyId, UUID userId, UUID bucketId, CommentRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    BucketItem item = findItem(familyId, bucketId);
    bucketCommentRepository.save(
        BucketComment.write(item.getId(), userId, request.body().strip(), Instant.now(clock)));
    return toResponse(item, userId);
  }

  /** BucketController.deleteComment가 부른다. 쓴 사람만 지운다. */
  @Transactional
  public void deleteComment(UUID familyId, UUID userId, UUID bucketId, UUID commentId) {
    familyAccess.requireActiveMember(familyId, userId);
    BucketItem item = findItem(familyId, bucketId);
    BucketComment comment = bucketCommentRepository.findByIdAndBucketItemId(commentId, item.getId())
        .orElseThrow(() -> new CustomException(BucketErrorCode.COMMENT_NOT_FOUND));
    if (!comment.isWrittenBy(userId)) {
      throw new CustomException(BucketErrorCode.NOT_COMMENT_AUTHOR);
    }
    bucketCommentRepository.delete(comment);
  }

  private BucketItem findItem(UUID familyId, UUID bucketId) {
    return bucketItemRepository.findByIdAndFamilyId(bucketId, familyId)
        .orElseThrow(() -> new CustomException(BucketErrorCode.BUCKET_NOT_FOUND));
  }

  private BucketItem findOwnItem(UUID familyId, UUID userId, UUID bucketId) {
    BucketItem item = findItem(familyId, bucketId);
    if (!item.isProposedBy(userId)) {
      throw new CustomException(BucketErrorCode.NOT_BUCKET_PROPOSER);
    }
    return item;
  }

  /** 함께할 사람이 모두 지금 구성원인지 확인하고, 중복을 뺀 목록을 돌려준다. */
  private List<UUID> requireActiveMembers(UUID familyId, List<UUID> userIds) {
    List<UUID> distinct = userIds.stream().distinct().toList();
    if (!new HashSet<>(familyAccess.activeMemberIds(familyId)).containsAll(distinct)) {
      throw new CustomException(BucketErrorCode.BUCKET_MEMBER_INVALID);
    }
    return distinct;
  }

  private void saveParticipants(UUID bucketItemId, List<UUID> userIds) {
    List<BucketParticipant> participants = userIds.stream()
        .map(memberId -> BucketParticipant.of(bucketItemId, memberId))
        .toList();
    bucketParticipantRepository.saveAll(participants);
  }

  /** 버킷 하나의 응답. 목록과 같은 조립 코드를 쓴다. */
  private BucketResponse toResponse(BucketItem item, UUID viewerId) {
    return toResponses(List.of(item), viewerId).getFirst();
  }

  /** 버킷 여러 개의 하위 줄(함께할 사람, 나도, 한마디, 사진)을 테이블마다 한 번씩만 읽어서 붙인다. 버킷 수만큼 쿼리가 나가지 않게 하려는 것이다. */
  private List<BucketResponse> toResponses(List<BucketItem> items, UUID viewerId) {
    List<UUID> ids = items.stream().map(BucketItem::getId).toList();
    Map<UUID, List<UUID>> withIds = bucketParticipantRepository.findAllByBucketItemIdIn(ids)
        .stream()
        .collect(Collectors.groupingBy(
            BucketParticipant::getBucketItemId,
            Collectors.mapping(BucketParticipant::getUserId, Collectors.toList())));
    Map<UUID, List<UUID>> meTooIds = bucketMeTooRepository.findAllByBucketItemIdInOrderByCreatedAtAsc(ids)
        .stream()
        .collect(Collectors.groupingBy(
            BucketMeToo::getBucketItemId,
            Collectors.mapping(BucketMeToo::getUserId, Collectors.toList())));
    Map<UUID, List<BucketResponse.CommentResponse>> comments = bucketCommentRepository
        .findAllByBucketItemIdInOrderByCreatedAtAsc(ids)
        .stream()
        .collect(Collectors.groupingBy(
            BucketComment::getBucketItemId,
            Collectors.mapping(
                comment -> new BucketResponse.CommentResponse(
                    comment.getId(),
                    comment.getAuthorId(),
                    comment.getBody(),
                    comment.getCreatedAt(),
                    comment.isWrittenBy(viewerId)),
                Collectors.toList())));
    Map<UUID, List<PhotoThumb>> donePhotos = bucketPhotoService.photosOf(ids);
    return items.stream()
        .map(item -> {
          List<UUID> itemMeToo = meTooIds.getOrDefault(item.getId(), List.of());
          return new BucketResponse(
              item.getId(),
              item.getTitle(),
              item.getProposerId(),
              item.getCreatedAt(),
              withIds.getOrDefault(item.getId(), List.of()),
              item.getWhenKind(),
              item.getWhenNote(),
              itemMeToo,
              itemMeToo.contains(viewerId),
              comments.getOrDefault(item.getId(), List.of()),
              item.isDone(),
              item.getDoneOn(),
              item.getDoneNote(),
              item.getDoneBy(),
              donePhotos.getOrDefault(item.getId(), List.of()));
        })
        .toList();
  }

  private static String blankToNull(String value) {
    if (value == null || value.isBlank()) {
      return null;
    }
    return value.strip();
  }
}
