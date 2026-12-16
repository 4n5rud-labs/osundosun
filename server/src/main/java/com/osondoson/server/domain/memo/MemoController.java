package com.osondoson.server.domain.memo;

import com.osondoson.server.domain.memo.dto.MemoListResponse;
import com.osondoson.server.domain.memo.dto.MemoRequest;
import com.osondoson.server.domain.memo.dto.MemoResponse;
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

/** 가족 메모 보드 API(/api/v1/families/{familyId}/memos). 현관 비밀번호, 병원 정보처럼 가족이 같이 보는 메모. */
@RestController
@RequestMapping("/api/v1/families/{familyId}/memos")
@RequiredArgsConstructor
public class MemoController {

  private final MemoService memoService;

  /** GET .../memos. 내가 볼 수 있는 메모만, 최근 고친 순서로. */
  @GetMapping
  public MemoListResponse getMemos(@CurrentUserId UUID userId, @PathVariable UUID familyId) {
    return memoService.getMemos(familyId, userId);
  }

  /** GET .../memos/{id}. 볼 수 없는 메모는 없는 것으로(404) 답한다. */
  @GetMapping("/{memoId}")
  public MemoResponse getMemo(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID memoId) {
    return memoService.getMemo(familyId, userId, memoId);
  }

  /** POST .../memos. 메모를 쓴다. 201. */
  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public MemoResponse create(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @Valid @RequestBody MemoRequest request) {
    return memoService.create(familyId, userId, request);
  }

  /** PUT .../memos/{id}. 볼 수 있는 사람은 누구나 고친다. */
  @PutMapping("/{memoId}")
  public MemoResponse update(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @PathVariable UUID memoId,
      @Valid @RequestBody MemoRequest request) {
    return memoService.update(familyId, userId, memoId, request);
  }

  /** DELETE .../memos/{id}. 볼 수 있는 사람은 누구나 지운다. 204. */
  @DeleteMapping("/{memoId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID memoId) {
    memoService.delete(familyId, userId, memoId);
  }
}
