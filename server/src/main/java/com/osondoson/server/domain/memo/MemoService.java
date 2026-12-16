package com.osondoson.server.domain.memo;

import com.osondoson.server.domain.family.FamilyAccess;
import com.osondoson.server.domain.memo.dto.MemoListResponse;
import com.osondoson.server.domain.memo.dto.MemoRequest;
import com.osondoson.server.domain.memo.dto.MemoResponse;
import com.osondoson.server.domain.memo.entity.Memo;
import com.osondoson.server.domain.memo.entity.MemoAudience;
import com.osondoson.server.domain.memo.repository.MemoAudienceRepository;
import com.osondoson.server.domain.memo.repository.MemoRepository;
import com.osondoson.server.global.error.CustomException;
import java.time.Clock;
import java.time.Instant;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 가족 메모 보드. 본문은 저장할 때 암호화하고 응답할 때 푼다. 볼 사람을 고른 메모는 그 사람들만 본다.
 * 잠금(locked)은 서버가 막는 것이 아니라 앱이 화면 잠금을 묻는 표시다. 서버가 막는 범위는 볼 사람이다.
 */
@Service
@RequiredArgsConstructor
public class MemoService {

  private final MemoRepository memoRepository;
  private final MemoAudienceRepository memoAudienceRepository;
  private final MemoCipher memoCipher;
  private final FamilyAccess familyAccess;
  private final Clock clock;

  /** MemoController.getMemos가 부른다. 볼 사람을 한 번에 읽고 내가 볼 수 있는 것만 남긴다. */
  @Transactional(readOnly = true)
  public MemoListResponse getMemos(UUID familyId, UUID userId) {
    familyAccess.requireActiveMember(familyId, userId);
    List<Memo> memos = memoRepository.findAllByFamilyIdOrderByUpdatedAtDesc(familyId);
    Map<UUID, List<UUID>> audiences = audiencesOf(memos);
    List<MemoResponse> visible = memos.stream()
        .filter(memo -> canSee(audiences.getOrDefault(memo.getId(), List.of()), userId))
        .map(memo -> toResponse(memo, audiences.getOrDefault(memo.getId(), List.of())))
        .toList();
    return new MemoListResponse(visible);
  }

  /** MemoController.getMemo가 부른다. */
  @Transactional(readOnly = true)
  public MemoResponse getMemo(UUID familyId, UUID userId, UUID memoId) {
    familyAccess.requireActiveMember(familyId, userId);
    Memo memo = findVisibleMemo(familyId, userId, memoId);
    return toResponse(memo, audiencesOf(List.of(memo)).getOrDefault(memo.getId(), List.of()));
  }

  /** MemoController.create가 부른다. 저장한 메모를 평문으로 돌려준다. */
  @Transactional
  public MemoResponse create(UUID familyId, UUID userId, MemoRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    List<UUID> audienceIds = normalizeAudience(familyId, userId, request.audienceIds());
    Instant now = Instant.now(clock);
    Memo memo = Memo.create(familyId, userId, now);
    write(memo, userId, request, now);
    memoRepository.save(memo);
    saveAudience(memo.getId(), audienceIds);
    return toResponse(memo, audienceIds);
  }

  /**
   * MemoController.update가 부른다. 볼 수 있는 사람은 누구나 고칠 수 있다.
   * saveAndFlush 뒤에 볼 사람을 지우는 이유: deleteAllByMemoId가 영속성 컨텍스트를 비워서, 그 전에 메모 변경을 DB에 반영해야 한다.
   */
  @Transactional
  public MemoResponse update(UUID familyId, UUID userId, UUID memoId, MemoRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    Memo memo = findVisibleMemo(familyId, userId, memoId);
    List<UUID> audienceIds = normalizeAudience(familyId, userId, request.audienceIds());
    write(memo, userId, request, Instant.now(clock));
    memoRepository.saveAndFlush(memo);
    memoAudienceRepository.deleteAllByMemoId(memo.getId());
    saveAudience(memo.getId(), audienceIds);
    return toResponse(memo, audienceIds);
  }

  /** MemoController.delete가 부른다. 볼 사람 줄은 ON DELETE CASCADE로 같이 지워진다. */
  @Transactional
  public void delete(UUID familyId, UUID userId, UUID memoId) {
    familyAccess.requireActiveMember(familyId, userId);
    memoRepository.delete(findVisibleMemo(familyId, userId, memoId));
  }

  /** 본문을 암호화해 메모에 쓴다. */
  private void write(Memo memo, UUID userId, MemoRequest request, Instant now) {
    byte[] cipher = memoCipher.encrypt(request.content().strip(), memo.associatedData());
    memo.write(request.category(), request.title().strip(), cipher, request.locked(), userId, now);
  }

  /** 볼 수 없는 메모는 MEMO_NOT_FOUND(404). 403으로 답하면 "그런 메모가 있다"는 것을 알려 주게 된다. */
  private Memo findVisibleMemo(UUID familyId, UUID userId, UUID memoId) {
    Memo memo = memoRepository.findByIdAndFamilyId(memoId, familyId)
        .orElseThrow(() -> new CustomException(MemoErrorCode.MEMO_NOT_FOUND));
    if (!canSee(audiencesOf(List.of(memo)).getOrDefault(memo.getId(), List.of()), userId)) {
      throw new CustomException(MemoErrorCode.MEMO_NOT_FOUND);
    }
    return memo;
  }

  /** 고른 사람이 있으면 쓴 사람을 넣는다. 내가 쓴 메모를 내가 못 보는 일을 막는다. */
  private List<UUID> normalizeAudience(UUID familyId, UUID userId, List<UUID> requested) {
    if (requested.isEmpty()) {
      return List.of();
    }
    List<UUID> audience = Stream.concat(Stream.of(userId), requested.stream()).distinct().toList();
    if (!new HashSet<>(familyAccess.activeMemberIds(familyId)).containsAll(audience)) {
      throw new CustomException(MemoErrorCode.MEMO_AUDIENCE_INVALID);
    }
    return audience;
  }

  private void saveAudience(UUID memoId, List<UUID> audienceIds) {
    memoAudienceRepository.saveAll(audienceIds.stream().map(id -> MemoAudience.of(memoId, id)).toList());
  }

  /** 메모마다 볼 사람 목록. 줄이 없는 메모는 Map에 없고, 그때는 가족 모두가 본다. */
  private Map<UUID, List<UUID>> audiencesOf(List<Memo> memos) {
    List<UUID> ids = memos.stream().map(Memo::getId).toList();
    return memoAudienceRepository.findAllByMemoIdIn(ids)
        .stream()
        .collect(Collectors.groupingBy(
            MemoAudience::getMemoId,
            Collectors.mapping(MemoAudience::getUserId, Collectors.toList())));
  }

  /** 볼 사람이 비었으면 모두, 아니면 목록에 있는 사람만. */
  private static boolean canSee(List<UUID> audience, UUID userId) {
    return audience.isEmpty() || audience.contains(userId);
  }

  /** 응답을 만들면서 본문을 푼다. 목록에서도 본문을 주는 이유: 메모 보드 화면이 카드에 본문 첫 줄을 보여 준다. */
  private MemoResponse toResponse(Memo memo, List<UUID> audienceIds) {
    return new MemoResponse(
        memo.getId(),
        memo.getCategory(),
        memo.getTitle(),
        memoCipher.decrypt(memo.getContentCipher(), memo.associatedData()),
        memo.isLocked(),
        audienceIds,
        memo.getUpdatedBy(),
        memo.getUpdatedAt());
  }
}
