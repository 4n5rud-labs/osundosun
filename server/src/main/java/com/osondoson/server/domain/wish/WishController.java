package com.osondoson.server.domain.wish;

import com.osondoson.server.domain.wish.dto.WishCountsResponse;
import com.osondoson.server.domain.wish.dto.WishListResponse;
import com.osondoson.server.domain.wish.dto.WishRequest;
import com.osondoson.server.domain.wish.dto.WishResponse;
import com.osondoson.server.global.security.CurrentUserId;
import jakarta.validation.Valid;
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

/** 위시리스트 API(/api/v1/families/{familyId}/wishes). */
@RestController
@RequestMapping("/api/v1/families/{familyId}/wishes")
@RequiredArgsConstructor
public class WishController {

  private final WishService wishService;

  /** GET .../wishes/counts. 구성원마다 올린 개수. */
  @GetMapping("/counts")
  public WishCountsResponse getCounts(@CurrentUserId UUID userId, @PathVariable UUID familyId) {
    return wishService.getCounts(familyId, userId);
  }

  /** GET .../wishes?ownerId=. 한 사람의 위시 목록. */
  @GetMapping
  public WishListResponse getWishesOf(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @RequestParam UUID ownerId) {
    return wishService.getWishesOf(familyId, userId, ownerId);
  }

  /** GET .../wishes/{id}. 위시 상세. */
  @GetMapping("/{wishId}")
  public WishResponse getWish(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID wishId) {
    return wishService.getWish(familyId, userId, wishId);
  }

  /** POST .../wishes. 내 위시를 올린다. 201. */
  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public WishResponse create(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @Valid @RequestBody WishRequest request) {
    return wishService.create(familyId, userId, request);
  }

  /** PUT .../wishes/{id}. 내 위시를 고친다. */
  @PutMapping("/{wishId}")
  public WishResponse update(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @PathVariable UUID wishId,
      @Valid @RequestBody WishRequest request) {
    return wishService.update(familyId, userId, wishId, request);
  }

  /** DELETE .../wishes/{id}. 내 위시를 지운다. 204. */
  @DeleteMapping("/{wishId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID wishId) {
    wishService.delete(familyId, userId, wishId);
  }
}
