package com.osondoson.server.domain.bucket;

import com.osondoson.server.domain.bucket.dto.BucketListResponse;
import com.osondoson.server.domain.bucket.dto.BucketRequest;
import com.osondoson.server.domain.bucket.dto.BucketResponse;
import com.osondoson.server.domain.bucket.dto.CommentRequest;
import com.osondoson.server.domain.bucket.dto.CompleteBucketRequest;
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
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 가족 버킷리스트 API(/api/v1/families/{familyId}/buckets). */
@RestController
@RequestMapping("/api/v1/families/{familyId}/buckets")
@RequiredArgsConstructor
public class BucketController {

  private final BucketService bucketService;

  /** GET .../buckets. 하고 싶어요 다음에 해냈어요. */
  @GetMapping
  public BucketListResponse getItems(@CurrentUserId UUID userId, @PathVariable UUID familyId) {
    return bucketService.getItems(familyId, userId);
  }

  /** GET .../buckets/{id}. 버킷 상세(함께할 사람, 나도, 한마디, 해낸 사진). */
  @GetMapping("/{bucketId}")
  public BucketResponse getItem(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID bucketId) {
    return bucketService.getItem(familyId, userId, bucketId);
  }

  /** POST .../buckets. 버킷을 올린다. 201. */
  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public BucketResponse create(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @Valid @RequestBody BucketRequest request) {
    return bucketService.create(familyId, userId, request);
  }

  /** PUT .../buckets/{id}. 올린 사람이 고친다. 해낸 버킷은 고칠 수 없다. */
  @PutMapping("/{bucketId}")
  public BucketResponse update(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @PathVariable UUID bucketId,
      @Valid @RequestBody BucketRequest request) {
    return bucketService.update(familyId, userId, bucketId, request);
  }

  /** DELETE .../buckets/{id}. 올린 사람이 지운다. 204. */
  @DeleteMapping("/{bucketId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID bucketId) {
    bucketService.delete(familyId, userId, bucketId);
  }

  /** PUT .../buckets/{id}/me-too. "나도"를 누른다. PUT과 DELETE로 나눈 이유: 토글 하나로 두면 두 번 빠르게 눌렀을 때 결과를 알 수 없다. */
  @PutMapping("/{bucketId}/me-too")
  public BucketResponse addMeToo(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID bucketId) {
    return bucketService.addMeToo(familyId, userId, bucketId);
  }

  /** DELETE .../buckets/{id}/me-too. "나도"를 뺀다. 갱신된 버킷을 돌려주므로 204가 아니라 200이다. */
  @DeleteMapping("/{bucketId}/me-too")
  public BucketResponse removeMeToo(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID bucketId) {
    return bucketService.removeMeToo(familyId, userId, bucketId);
  }

  /** POST .../buckets/{id}/complete. 해냈어요. 사진은 앨범의 버킷리스트 폴더에도 들어간다. */
  @PostMapping("/{bucketId}/complete")
  public BucketResponse complete(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @PathVariable UUID bucketId,
      @Valid @RequestBody CompleteBucketRequest request) {
    return bucketService.complete(familyId, userId, bucketId, request);
  }

  /** POST .../buckets/{id}/comments. 한마디를 쓰고 갱신된 버킷을 돌려준다. 201. */
  @PostMapping("/{bucketId}/comments")
  @ResponseStatus(HttpStatus.CREATED)
  public BucketResponse addComment(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @PathVariable UUID bucketId,
      @Valid @RequestBody CommentRequest request) {
    return bucketService.addComment(familyId, userId, bucketId, request);
  }

  /** DELETE .../buckets/{id}/comments/{commentId}. 쓴 사람이 한마디를 지운다. 204. */
  @DeleteMapping("/{bucketId}/comments/{commentId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void deleteComment(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @PathVariable UUID bucketId,
      @PathVariable UUID commentId) {
    bucketService.deleteComment(familyId, userId, bucketId, commentId);
  }
}
