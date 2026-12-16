package com.osondoson.server.domain.poll;

import com.osondoson.server.domain.family.FamilyAccess;
import com.osondoson.server.domain.poll.dto.AddOptionRequest;
import com.osondoson.server.domain.poll.dto.CreatePollRequest;
import com.osondoson.server.domain.poll.dto.DecidePollRequest;
import com.osondoson.server.domain.poll.dto.NudgeResponse;
import com.osondoson.server.domain.poll.dto.PollListResponse;
import com.osondoson.server.domain.poll.dto.PollResponse;
import com.osondoson.server.domain.poll.dto.VoteRequest;
import com.osondoson.server.domain.poll.entity.Poll;
import com.osondoson.server.domain.poll.entity.PollNudge;
import com.osondoson.server.domain.poll.entity.PollOption;
import com.osondoson.server.domain.poll.entity.PollVote;
import com.osondoson.server.domain.poll.repository.PollNudgeRepository;
import com.osondoson.server.domain.poll.repository.PollOptionRepository;
import com.osondoson.server.domain.poll.repository.PollRepository;
import com.osondoson.server.domain.poll.repository.PollVoteRepository;
import com.osondoson.server.domain.notification.Notifier;
import com.osondoson.server.domain.notification.entity.NotificationKind;
import com.osondoson.server.global.error.CustomException;
import java.time.Clock;
import java.time.Instant;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 가족 투표.
 * 동시성: 표 바꾸기, 선택지 더하기, 끝내기, 결과 정하기, 지우기, 재촉은 모두 투표 줄을 FOR UPDATE로 잡고 한다(PollRepository.findForUpdate).
 * 이유는 두 가지다. 끝내기와 표 넣기가 엇갈리면 "끝난 뒤 들어간 표"가 생길 수 있고, 같은 사람이 버튼을 빠르게 두 번 누르면
 * "지우고 다시 넣기" 두 개가 겹쳐 (poll_id, option_id, user_id) 유니크 위반이 난다. 가족 단위라 경쟁이 거의 없어서 락 비용은 작다.
 */
@Service
@RequiredArgsConstructor
public class PollService {

  private static final int MAX_OPTIONS = 20;

  private final PollRepository pollRepository;
  private final PollOptionRepository pollOptionRepository;
  private final PollVoteRepository pollVoteRepository;
  private final PollNudgeRepository pollNudgeRepository;
  private final FamilyAccess familyAccess;
  private final Notifier notifier;
  private final Clock clock;

  /**
   * PollController.getPolls가 부른다. 정렬: 받는 중인 것 먼저(최근 만든 순), 끝난 것은 최근 끝난 순.
   * 마감 시각이 지났는지는 지금 시각으로 계산해야 해서 DB 정렬 대신 메모리에서 정렬한다. 가족 투표는 많아야 수십 개다.
   */
  @Transactional(readOnly = true)
  public PollListResponse getPolls(UUID familyId, UUID userId) {
    familyAccess.requireActiveMember(familyId, userId);
    Instant now = Instant.now(clock);
    Comparator<Poll> order = Comparator
        .comparing((Poll poll) -> poll.isClosed(now))
        .thenComparing(poll -> poll.endedAt(now), Comparator.nullsFirst(Comparator.reverseOrder()))
        .thenComparing(Poll::getCreatedAt, Comparator.reverseOrder());
    List<Poll> polls = pollRepository.findAllByFamilyIdOrderByCreatedAtDesc(familyId)
        .stream()
        .sorted(order)
        .toList();
    return new PollListResponse(toResponses(familyId, polls, userId, now));
  }

  /** PollController.getPoll이 부른다. */
  @Transactional(readOnly = true)
  public PollResponse getPoll(UUID familyId, UUID userId, UUID pollId) {
    familyAccess.requireActiveMember(familyId, userId);
    return toResponse(findPoll(familyId, pollId), userId);
  }

  /** PollController.create가 부른다. 마감이 지금보다 앞이거나 같은 선택지가 있으면 막는다. 만든 사람은 알림에서 뺀다. */
  @Transactional
  public PollResponse create(UUID familyId, UUID userId, CreatePollRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    Instant now = Instant.now(clock);
    if (request.deadline() != null && !request.deadline().isAfter(now)) {
      throw new CustomException(PollErrorCode.POLL_DEADLINE_INVALID);
    }
    List<String> labels = request.options().stream().map(String::strip).toList();
    if (labels.stream().distinct().count() != labels.size()) {
      throw new CustomException(PollErrorCode.POLL_OPTION_DUPLICATE);
    }
    Poll poll = pollRepository.save(Poll.create(
        familyId,
        userId,
        request.question().strip(),
        request.multiple(),
        request.allowAdd(),
        request.deadline(),
        now));
    List<PollOption> options = IntStream.range(0, labels.size())
        .mapToObj(index -> PollOption.of(poll.getId(), labels.get(index), userId, index))
        .toList();
    pollOptionRepository.saveAll(options);
    notifier.toOthers(familyId, new Notifier.Notice(
        NotificationKind.POLL, userId, poll.getId().toString(), "{actor} 투표를 열었어요", poll.getQuestion()));
    return toResponse(poll, userId);
  }

  /**
   * PollController.vote가 부른다. 갱신된 투표를 돌려줘서 앱이 다시 조회하지 않고 화면을 바꾼다.
   * "지우고 다시 넣기"로 처리하는 이유: 앱은 지금 고른 상태만 보내면 되고, 서버는 무엇을 빼고 더했는지 비교할 필요가 없다.
   */
  @Transactional
  public PollResponse vote(UUID familyId, UUID userId, UUID pollId, VoteRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    Poll poll = findOpenPollForUpdate(familyId, pollId);
    Set<UUID> optionIds = Set.copyOf(request.optionIds());
    if (!poll.isMultiSelect() && optionIds.size() > 1) {
      throw new CustomException(PollErrorCode.POLL_SINGLE_CHOICE);
    }
    Set<UUID> pollOptionIds = pollOptionRepository.findAllByPollIdOrderBySortOrderAsc(pollId)
        .stream()
        .map(PollOption::getId)
        .collect(Collectors.toSet());
    if (!pollOptionIds.containsAll(optionIds)) {
      throw new CustomException(PollErrorCode.POLL_OPTION_NOT_FOUND);
    }
    Instant now = Instant.now(clock);
    pollVoteRepository.deleteAllByPollIdAndUserId(pollId, userId);
    List<PollVote> votes = optionIds.stream()
        .map(optionId -> PollVote.of(pollId, optionId, userId, now))
        .toList();
    pollVoteRepository.saveAll(votes);
    return toResponse(poll, userId);
  }

  /** PollController.addOption이 부른다. 20개까지, 같은 글은 막는다. 새 선택지는 맨 뒤에 붙인다. */
  @Transactional
  public PollResponse addOption(UUID familyId, UUID userId, UUID pollId, AddOptionRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    Poll poll = findOpenPollForUpdate(familyId, pollId);
    if (!poll.isMembersCanAdd() && !poll.isCreatedBy(userId)) {
      throw new CustomException(PollErrorCode.POLL_ADD_NOT_ALLOWED);
    }
    List<PollOption> options = pollOptionRepository.findAllByPollIdOrderBySortOrderAsc(pollId);
    if (options.size() >= MAX_OPTIONS) {
      throw new CustomException(PollErrorCode.POLL_OPTIONS_FULL);
    }
    String label = request.label().strip();
    if (options.stream().anyMatch(option -> option.getLabel().equals(label))) {
      throw new CustomException(PollErrorCode.POLL_OPTION_DUPLICATE);
    }
    int nextOrder = options.stream().mapToInt(PollOption::getSortOrder).max().orElse(-1) + 1;
    pollOptionRepository.save(PollOption.of(pollId, label, userId, nextOrder));
    return toResponse(poll, userId);
  }

  /** PollController.close가 부른다. 이미 끝났으면 그대로 돌려준다. 같은 버튼을 두 번 눌러도 에러가 나지 않게 하려는 것이다. */
  @Transactional
  public PollResponse close(UUID familyId, UUID userId, UUID pollId) {
    familyAccess.requireActiveMember(familyId, userId);
    Poll poll = pollRepository.findForUpdate(pollId, familyId)
        .orElseThrow(() -> new CustomException(PollErrorCode.POLL_NOT_FOUND));
    if (!poll.isCreatedBy(userId)) {
      throw new CustomException(PollErrorCode.NOT_POLL_CREATOR);
    }
    Instant now = Instant.now(clock);
    if (!poll.isClosed(now)) {
      poll.close(now);
    }
    return toResponse(poll, userId);
  }

  /**
   * PollController.decide가 부른다. 만든 사람이 결과를 정한다. 아직 받는 중이면 지금 끝낸다. 다시 부르면 결과를 바꾼다.
   * 결과가 실제로 바뀔 때만 알림을 보낸다. 같은 결과를 다시 눌러 가족에게 같은 알림이 두 번 가는 것을 막는다.
   */
  @Transactional
  public PollResponse decide(UUID familyId, UUID userId, UUID pollId, DecidePollRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    Poll poll = pollRepository.findForUpdate(pollId, familyId)
        .orElseThrow(() -> new CustomException(PollErrorCode.POLL_NOT_FOUND));
    if (!poll.isCreatedBy(userId)) {
      throw new CustomException(PollErrorCode.NOT_POLL_CREATOR);
    }
    PollOption option = pollOptionRepository.findAllByPollIdInOrderBySortOrderAsc(List.of(poll.getId()))
        .stream()
        .filter(candidate -> candidate.getId().equals(request.optionId()))
        .findFirst()
        .orElseThrow(() -> new CustomException(PollErrorCode.POLL_OPTION_NOT_FOUND));
    boolean changed = !option.getId().equals(poll.getDecidedOptionId());
    poll.decide(option.getId(), Instant.now(clock));
    if (changed) {
      notifier.toOthers(familyId, new Notifier.Notice(
          NotificationKind.POLL, userId, poll.getId().toString(),
          "{actor} 투표 결과를 정했어요", poll.getQuestion() + ": " + option.getLabel()));
    }
    return toResponse(poll, userId);
  }

  /** PollController.delete가 부른다. 만든 사람만 지운다. 선택지, 표, 재촉 기록은 DB의 ON DELETE CASCADE로 함께 지워진다. */
  @Transactional
  public void delete(UUID familyId, UUID userId, UUID pollId) {
    familyAccess.requireActiveMember(familyId, userId);
    Poll poll = pollRepository.findForUpdate(pollId, familyId)
        .orElseThrow(() -> new CustomException(PollErrorCode.POLL_NOT_FOUND));
    if (!poll.isCreatedBy(userId)) {
      throw new CustomException(PollErrorCode.NOT_POLL_CREATOR);
    }
    pollRepository.deleteDirectly(poll.getId());
  }

  /**
   * PollController.nudge가 부른다. 아직 안 한 지금 구성원에게 알림을 보낸다. 나와 6시간 안에 이미 받은 사람은 뺀다.
   * 이번에 보낸 사람 목록을 돌려줘서, 앱은 아무도 없으면 "이미 알렸어요"를 보여 줄 수 있다.
   */
  @Transactional
  public NudgeResponse nudge(UUID familyId, UUID userId, UUID pollId) {
    familyAccess.requireActiveMember(familyId, userId);
    Poll poll = findOpenPollForUpdate(familyId, pollId);
    Instant now = Instant.now(clock);
    Set<UUID> voterIds = pollVoteRepository.findAllByPollIdInOrderByCreatedAtAsc(List.of(poll.getId()))
        .stream()
        .map(PollVote::getUserId)
        .collect(Collectors.toSet());
    Set<UUID> recentlyNudged = pollNudgeRepository
        .findAllByPollIdAndCreatedAtAfter(poll.getId(), now.minus(PollNudge.COOLDOWN))
        .stream()
        .map(PollNudge::getToUserId)
        .collect(Collectors.toSet());
    List<UUID> targets = familyAccess.activeMemberIds(familyId)
        .stream()
        .filter(memberId -> !memberId.equals(userId))
        .filter(memberId -> !voterIds.contains(memberId))
        .filter(memberId -> !recentlyNudged.contains(memberId))
        .toList();
    List<PollNudge> nudges = targets.stream()
        .map(targetId -> PollNudge.of(poll.getId(), userId, targetId, now))
        .toList();
    pollNudgeRepository.saveAll(nudges);
    notifier.toMembers(familyId, targets, new Notifier.Notice(
        NotificationKind.POLL, userId, poll.getId().toString(), "{actor} 투표를 기다리고 있어요", poll.getQuestion()));
    return new NudgeResponse(targets);
  }

  private Poll findPoll(UUID familyId, UUID pollId) {
    return pollRepository.findByIdAndFamilyId(pollId, familyId)
        .orElseThrow(() -> new CustomException(PollErrorCode.POLL_NOT_FOUND));
  }

  /** 잠그고 읽은 뒤 끝난 투표면 POLL_CLOSED를 던진다. 표와 선택지 추가처럼 받는 중에만 되는 동작이 쓴다. */
  private Poll findOpenPollForUpdate(UUID familyId, UUID pollId) {
    Poll poll = pollRepository.findForUpdate(pollId, familyId)
        .orElseThrow(() -> new CustomException(PollErrorCode.POLL_NOT_FOUND));
    if (poll.isClosed(Instant.now(clock))) {
      throw new CustomException(PollErrorCode.POLL_CLOSED);
    }
    return poll;
  }

  /** 투표 하나의 응답. 목록과 같은 조립 코드를 쓰려고 toResponses에 한 개짜리 목록을 넘긴다. */
  private PollResponse toResponse(Poll poll, UUID viewerId) {
    return toResponses(poll.getFamilyId(), List.of(poll), viewerId, Instant.now(clock)).getFirst();
  }

  /**
   * 여러 투표의 응답을 만든다. 선택지와 표를 테이블마다 한 번씩만 읽어 Map으로 묶은 뒤 붙인다(투표 수만큼 쿼리가 나가지 않게).
   * addedById는 만든 사람이 더한 선택지에는 null로 둔다. 앱이 "누가 더했어요" 표시를 가족이 더한 것에만 붙이게 하려는 것이다.
   */
  private List<PollResponse> toResponses(UUID familyId, List<Poll> polls, UUID viewerId, Instant now) {
    List<UUID> pollIds = polls.stream().map(Poll::getId).toList();
    List<UUID> memberIds = familyAccess.activeMemberIds(familyId);
    Map<UUID, List<PollOption>> optionsByPoll = pollOptionRepository.findAllByPollIdInOrderBySortOrderAsc(pollIds)
        .stream()
        .collect(Collectors.groupingBy(PollOption::getPollId));
    Map<UUID, List<UUID>> votersByOption = pollVoteRepository.findAllByPollIdInOrderByCreatedAtAsc(pollIds)
        .stream()
        .collect(Collectors.groupingBy(
            PollVote::getOptionId,
            Collectors.mapping(PollVote::getUserId, Collectors.toList())));
    return polls.stream()
        .map(poll -> {
          List<PollOption> options = optionsByPoll.getOrDefault(poll.getId(), List.of());
          List<PollResponse.OptionResponse> optionResponses = options.stream()
              .map(option -> new PollResponse.OptionResponse(
                  option.getId(),
                  option.getLabel(),
                  votersByOption.getOrDefault(option.getId(), List.of()),
                  poll.isCreatedBy(option.getAddedBy()) ? null : option.getAddedBy()))
              .toList();
          List<UUID> myOptionIds = optionResponses.stream()
              .filter(option -> option.voterIds().contains(viewerId))
              .map(PollResponse.OptionResponse::id)
              .toList();
          return new PollResponse(
              poll.getId(),
              poll.getQuestion(),
              poll.isMultiSelect(),
              poll.isMembersCanAdd(),
              poll.getCreatedBy(),
              poll.getCreatedAt(),
              poll.getClosesAt(),
              poll.isClosed(now),
              poll.endedAt(now),
              poll.getDecidedOptionId(),
              memberIds,
              myOptionIds,
              optionResponses);
        })
        .toList();
  }
}
