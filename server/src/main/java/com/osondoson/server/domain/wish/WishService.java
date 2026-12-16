package com.osondoson.server.domain.wish;

import com.osondoson.server.domain.family.FamilyAccess;
import com.osondoson.server.domain.media.MediaService;
import com.osondoson.server.domain.wish.dto.WishCountsResponse;
import com.osondoson.server.domain.wish.dto.WishListResponse;
import com.osondoson.server.domain.wish.dto.WishRequest;
import com.osondoson.server.domain.wish.dto.WishResponse;
import com.osondoson.server.domain.wish.entity.WishItem;
import com.osondoson.server.domain.wish.repository.WishItemRepository;
import com.osondoson.server.domain.wish.repository.WishItemRepository.OwnerCount;
import com.osondoson.server.global.error.CustomException;
import java.time.Clock;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 위시리스트. 가족마다 따로 두고 올린 사람만 고치거나 지운다. 누가 준비할지 같은 기능은 일부러 없다(기획 결정). */
@Service
@RequiredArgsConstructor
public class WishService {

  private final WishItemRepository wishItemRepository;
  private final MediaService mediaService;
  private final FamilyAccess familyAccess;
  private final Clock clock;

  /** 위시리스트 첫 화면(사람 목록과 개수). 올린 게 없는 구성원도 0으로 넣는다. 앱이 "아직 없어요"를 보여 주려면 사람이 빠지면 안 된다. */
  @Transactional(readOnly = true)
  public WishCountsResponse getCounts(UUID familyId, UUID userId) {
    familyAccess.requireActiveMember(familyId, userId);
    Map<UUID, Long> counts = wishItemRepository.countByOwner(familyId)
        .stream()
        .collect(Collectors.toMap(OwnerCount::getOwnerId, OwnerCount::getCount));
    List<WishCountsResponse.Item> members = familyAccess.activeMemberIds(familyId)
        .stream()
        .map(memberId -> new WishCountsResponse.Item(memberId, counts.getOrDefault(memberId, 0L)))
        .toList();
    return new WishCountsResponse(members);
  }

  /** 한 사람의 위시 목록(최근 올린 순). 사진 주소는 한 번에 서명한다. */
  @Transactional(readOnly = true)
  public WishListResponse getWishesOf(UUID familyId, UUID userId, UUID ownerId) {
    familyAccess.requireActiveMember(familyId, userId);
    List<WishItem> items = wishItemRepository.findAllByFamilyIdAndOwnerIdOrderByCreatedAtDesc(familyId, ownerId);
    Map<UUID, String> urls = mediaService.urlsOf(
        items.stream().map(WishItem::getMediaId).filter(Objects::nonNull).toList());
    List<WishResponse> wishes = items.stream()
        .map(wish -> WishResponse.of(wish, userId, urls.get(wish.getMediaId())))
        .toList();
    return new WishListResponse(wishes);
  }

  /** 위시 상세. */
  @Transactional(readOnly = true)
  public WishResponse getWish(UUID familyId, UUID userId, UUID wishId) {
    familyAccess.requireActiveMember(familyId, userId);
    return toResponse(findWish(familyId, wishId), userId);
  }

  /** 늘 내 위시리스트에 올린다. 남의 목록에 대신 올리는 기능은 없다. */
  @Transactional
  public WishResponse create(UUID familyId, UUID userId, WishRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    WishItem wish = WishItem.create(
        familyId,
        userId,
        request.title().strip(),
        request.price(),
        blankToNull(request.link()),
        blankToNull(request.note()),
        Instant.now(clock));
    changePhoto(familyId, userId, wish, request.photoMediaId());
    return toResponse(wishItemRepository.save(wish), userId);
  }

  /** 올린 사람만 고친다. 모든 칸을 통째로 바꾼다(PUT). */
  @Transactional
  public WishResponse update(UUID familyId, UUID userId, UUID wishId, WishRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    WishItem wish = findOwnWish(familyId, userId, wishId);
    wish.update(
        request.title().strip(),
        request.price(),
        blankToNull(request.link()),
        blankToNull(request.note()),
        Instant.now(clock));
    changePhoto(familyId, userId, wish, request.photoMediaId());
    return toResponse(wish, userId);
  }

  /** 올린 사람만 지운다. 줄을 먼저 지우고 flush한 뒤 사진을 지운다. 사진 줄을 먼저 지우면 wish_item.media_id 외래 키에 걸린다. */
  @Transactional
  public void delete(UUID familyId, UUID userId, UUID wishId) {
    familyAccess.requireActiveMember(familyId, userId);
    WishItem wish = findOwnWish(familyId, userId, wishId);
    UUID mediaId = wish.getMediaId();
    wishItemRepository.delete(wish);
    if (mediaId != null) {
      wishItemRepository.flush();
      mediaService.delete(mediaId);
    }
  }

  /** 같은 사진이면 그대로 두고, 바뀌면 새 사진을 붙이고 옛 사진 파일은 지운다. */
  private void changePhoto(UUID familyId, UUID userId, WishItem wish, UUID newMediaId) {
    UUID oldMediaId = wish.getMediaId();
    if (Objects.equals(oldMediaId, newMediaId)) {
      return;
    }
    if (newMediaId != null) {
      mediaService.attach(familyId, userId, List.of(newMediaId));
    }
    wish.changePhoto(newMediaId);
    if (oldMediaId != null) {
      wishItemRepository.flush();
      mediaService.delete(oldMediaId);
    }
  }

  /** 한 줄짜리 응답. 사진이 있으면 주소를 서명해 붙인다. */
  private WishResponse toResponse(WishItem wish, UUID viewerId) {
    String url = null;
    if (wish.getMediaId() != null) {
      url = mediaService.urlsOf(List.of(wish.getMediaId())).get(wish.getMediaId());
    }
    return WishResponse.of(wish, viewerId, url);
  }

  private WishItem findWish(UUID familyId, UUID wishId) {
    return wishItemRepository.findByIdAndFamilyId(wishId, familyId)
        .orElseThrow(() -> new CustomException(WishErrorCode.WISH_NOT_FOUND));
  }

  /** 내가 올린 위시만 돌려준다. 아니면 NOT_WISH_OWNER(403). */
  private WishItem findOwnWish(UUID familyId, UUID userId, UUID wishId) {
    WishItem wish = findWish(familyId, wishId);
    if (!wish.isOwnedBy(userId)) {
      throw new CustomException(WishErrorCode.NOT_WISH_OWNER);
    }
    return wish;
  }

  /** 빈 문자열은 null로 저장한다. 앱이 "링크 없음"을 null 하나로만 판단하게 하려는 것이다. */
  private static String blankToNull(String value) {
    if (value == null || value.isBlank()) {
      return null;
    }
    return value.strip();
  }
}
