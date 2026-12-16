package com.osondoson.server.domain.dailypick;

import com.osondoson.server.domain.dailypick.dto.PickHistoryResponse;
import com.osondoson.server.domain.dailypick.dto.PickResultResponse;
import com.osondoson.server.domain.dailypick.dto.TodayPickResponse;
import com.osondoson.server.domain.dailypick.dto.VoteRequest;
import com.osondoson.server.domain.dailypick.entity.DailyPick;
import com.osondoson.server.domain.dailypick.entity.PickQuestion;
import com.osondoson.server.domain.dailypick.entity.PickVote;
import com.osondoson.server.domain.dailypick.repository.DailyPickRepository;
import com.osondoson.server.domain.dailypick.repository.PickQuestionRepository;
import com.osondoson.server.domain.dailypick.repository.PickVoteRepository;
import com.osondoson.server.domain.family.FamilyAccess;
import com.osondoson.server.domain.family.FamilyService;
import com.osondoson.server.domain.notification.Notifier;
import com.osondoson.server.domain.notification.entity.NotificationKind;
import com.osondoson.server.global.error.CustomException;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.YearMonth;
import java.time.ZoneId;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 오늘의 한 명. 가족마다 하루 한 질문(운영자가 넣은 질문에서 무작위)이 있고, 각자 가족 중 한 명을 고른다.
 * 결과는 나도 골라야 열린다(남의 답을 보고 따라 고르지 않게 하려는 기획).
 */
@Service
@RequiredArgsConstructor
public class DailyPickService {

  private final DailyPickRepository dailyPickRepository;
  private final PickQuestionRepository pickQuestionRepository;
  private final PickVoteRepository pickVoteRepository;
  private final FamilyAccess familyAccess;
  private final FamilyService familyService;
  private final Notifier notifier;
  private final Clock clock;

  /** DailyPickController.getToday와 vote가 부른다. 그날 질문이 없으면 만든다. 내가 고르기 전이면 결과 칸은 비운다. */
  @Transactional
  public TodayPickResponse getToday(UUID familyId, UUID userId) {
    familyAccess.requireActiveMember(familyId, userId);
    DailyPick pick = ensureToday(familyId);
    List<PickVote> votes = votesOf(List.of(pick)).getOrDefault(pick.getId(), List.of());
    int totalCount = familyAccess.activeMemberIds(familyId).size();
    UUID myPickId = votes.stream()
        .filter(vote -> vote.getVoterId().equals(userId))
        .map(PickVote::getTargetId)
        .findFirst()
        .orElse(null);
    String question = questionOf(pick);
    if (myPickId == null) {
      return new TodayPickResponse(pick.getDay(), question, votes.size(), totalCount, null, null, null, null);
    }
    List<PickResultResponse.Vote> ranked = rank(votes);
    long reasonCount = votes.stream().filter(vote -> vote.getReason() != null).count();
    return new TodayPickResponse(
        pick.getDay(),
        question,
        votes.size(),
        totalCount,
        myPickId,
        ranked.getFirst().memberId(),
        ranked.getFirst().voterIds().size(),
        (int) reasonCount);
  }

  /**
   * PUT .../today/vote에서 부른다. 고르기와 바꾸기가 같다(upsert). 갱신된 오늘 화면을 돌려준다.
   * 지금 구성원 모두가 처음으로 다 골랐을 때 한 번만 "결과가 다 모였어요" 알림을 보낸다. 고른 사람을 바꾸는 것은 새로 고른 것이 아니라서 다시 알리지 않는다.
   */
  @Transactional
  public TodayPickResponse vote(UUID familyId, UUID userId, VoteRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    if (!familyAccess.activeMemberIds(familyId).contains(request.memberId())) {
      throw new CustomException(DailyPickErrorCode.PICK_TARGET_INVALID);
    }
    DailyPick pick = ensureToday(familyId);
    List<PickVote> before = votesOf(List.of(pick)).getOrDefault(pick.getId(), List.of());
    boolean firstVote = before.stream().noneMatch(vote -> vote.getVoterId().equals(userId));
    pickVoteRepository.upsert(pick.getId(), userId, request.memberId(), blankToNull(request.reason()),
        Instant.now(clock));
    List<UUID> members = familyAccess.activeMemberIds(familyId);
    long votedMembers = before.stream().map(PickVote::getVoterId).filter(members::contains).count() + 1;
    if (firstVote && members.size() > 1 && votedMembers == members.size()) {
      notifier.toOthers(familyId, new Notifier.Notice(
          NotificationKind.PICK_RESULT, userId, pick.getDay().toString(),
          "오늘의 한 명 결과가 다 모였어요", questionOf(pick)));
    }
    return getToday(familyId, userId);
  }

  /**
   * DailyPickController.getResult가 부른다. 지난날 결과는 누구나 본다. 오늘 결과는 나도 골라야 열린다(PICK_RESULT_LOCKED).
   * 아무도 안 고른 날과 미래 날은 PICK_NOT_FOUND. 1등이 그달 몇 번째인지도 같이 준다(결과 화면의 "이번 달 3번째" 문구).
   */
  @Transactional(readOnly = true)
  public PickResultResponse getResult(UUID familyId, UUID userId, LocalDate date) {
    familyAccess.requireActiveMember(familyId, userId);
    LocalDate today = today(familyId);
    DailyPick pick = dailyPickRepository.findByFamilyIdAndDay(familyId, date)
        .filter(found -> !found.getDay().isAfter(today))
        .orElseThrow(() -> new CustomException(DailyPickErrorCode.PICK_NOT_FOUND));
    List<PickVote> votes = votesOf(List.of(pick)).getOrDefault(pick.getId(), List.of());
    boolean voted = votes.stream().anyMatch(vote -> vote.getVoterId().equals(userId));
    if (date.equals(today) && !voted) {
      throw new CustomException(DailyPickErrorCode.PICK_RESULT_LOCKED);
    }
    if (votes.isEmpty()) {
      throw new CustomException(DailyPickErrorCode.PICK_NOT_FOUND);
    }
    List<PickResultResponse.Vote> ranked = rank(votes);
    List<PickResultResponse.Reason> reasons = votes.stream()
        .filter(vote -> vote.getReason() != null)
        .map(vote -> new PickResultResponse.Reason(vote.getVoterId(), vote.getReason()))
        .toList();
    UUID winnerId = ranked.getFirst().memberId();
    long monthCount = winnersBetween(familyId, YearMonth.from(date).atDay(1), date)
        .values()
        .stream()
        .filter(winnerId::equals)
        .count();
    return new PickResultResponse(
        date,
        questionOf(pick),
        ranked,
        reasons,
        familyAccess.activeMemberIds(familyId).size(),
        (int) monthCount);
  }

  /** DailyPickController.getHistory가 부른다. 그달에 한 명이라도 고른 날만, 최근 날부터. */
  @Transactional(readOnly = true)
  public PickHistoryResponse getHistory(UUID familyId, UUID userId, YearMonth month) {
    familyAccess.requireActiveMember(familyId, userId);
    LocalDate today = today(familyId);
    LocalDate last = month.atEndOfMonth().isAfter(today) ? today : month.atEndOfMonth();
    List<DailyPick> picks = dailyPickRepository
        .findAllByFamilyIdAndDayBetweenOrderByDayDesc(familyId, month.atDay(1), last);
    Map<UUID, List<PickVote>> votes = votesOf(picks);
    // 오늘은 아직 끝나지 않아서, 내가 고르지 않았으면 오늘 결과는 빼고 보여 준다.
    List<DailyPick> visible = picks.stream()
        .filter(pick -> !votes.getOrDefault(pick.getId(), List.of()).isEmpty())
        .filter(pick -> !pick.getDay().equals(today) || votes.get(pick.getId()).stream()
            .anyMatch(vote -> vote.getVoterId().equals(userId)))
        .toList();
    Map<UUID, String> questions = questionsOf(visible);
    List<PickHistoryResponse.Entry> entries = visible.stream()
        .map(pick -> {
          PickResultResponse.Vote winner = rank(votes.get(pick.getId())).getFirst();
          return new PickHistoryResponse.Entry(
              pick.getDay(), questions.get(pick.getQuestionId()), winner.memberId(), winner.voterIds().size());
        })
        .toList();
    List<PickHistoryResponse.MemberCount> counts = entries.stream()
        .collect(Collectors.groupingBy(PickHistoryResponse.Entry::winnerId, LinkedHashMap::new, Collectors.counting()))
        .entrySet()
        .stream()
        .sorted(Map.Entry.<UUID, Long>comparingByValue().reversed())
        .map(entry -> new PickHistoryResponse.MemberCount(entry.getKey(), entry.getValue().intValue()))
        .toList();
    return new PickHistoryResponse(month, entries.size(), counts, entries);
  }

  /** 오늘의 질문을 정하고(이미 있으면 그대로) 그 글을 돌려준다. PickOpenJob가 아침 9시 알림 본문에 쓴다. */
  @Transactional
  public String openToday(UUID familyId) {
    return questionOf(ensureToday(familyId));
  }

  /**
   * 오늘 질문 줄을 찾거나 만든다. 질문은 이 가족이 아직 받지 않은 것 중 무작위, 다 돌았으면 가장 오래전에 받은 것.
   * 가족 둘이 동시에 열어도 하나만 생기도록 ON CONFLICT DO NOTHING으로 넣고 다시 읽는다(늦은 쪽은 먼저 넣은 질문을 받는다).
   */
  private DailyPick ensureToday(UUID familyId) {
    LocalDate today = today(familyId);
    return dailyPickRepository.findByFamilyIdAndDay(familyId, today)
        .orElseGet(() -> {
          UUID questionId = pickQuestionRepository.findUnusedRandom(familyId)
              .or(() -> pickQuestionRepository.findLeastRecent(familyId))
              .orElseThrow(() -> new CustomException(DailyPickErrorCode.PICK_NO_QUESTIONS));
          dailyPickRepository.insertIfAbsent(familyId, today, questionId, Instant.now(clock));
          return dailyPickRepository.findByFamilyIdAndDay(familyId, today).orElseThrow();
        });
  }

  /**
   * 뽑힌 사람별로 표를 묶어 순위를 매긴다. 표가 많은 순서이고, 같으면 그날 먼저 표를 받은 사람이 앞이다.
   * 동점 규칙을 정해 둔 이유: 같은 날 결과가 볼 때마다 바뀌면 안 된다.
   */
  private static List<PickResultResponse.Vote> rank(List<PickVote> votes) {
    Map<UUID, List<PickVote>> byTarget = votes.stream()
        .collect(Collectors.groupingBy(PickVote::getTargetId));
    return byTarget.entrySet()
        .stream()
        .sorted(Comparator
            .comparing((Map.Entry<UUID, List<PickVote>> entry) -> entry.getValue().size(), Comparator.reverseOrder())
            .thenComparing(entry -> entry.getValue().stream()
                .map(PickVote::getCreatedAt)
                .min(Comparator.naturalOrder())
                .orElseThrow()))
        .map(entry -> new PickResultResponse.Vote(
            entry.getKey(), entry.getValue().stream().map(PickVote::getVoterId).toList()))
        .toList();
  }

  /** 날마다 그날의 한 명. 아무도 고르지 않은 날은 빠진다. */
  private Map<LocalDate, UUID> winnersBetween(UUID familyId, LocalDate from, LocalDate to) {
    List<DailyPick> picks = dailyPickRepository.findAllByFamilyIdAndDayBetweenOrderByDayDesc(familyId, from, to);
    Map<UUID, List<PickVote>> votes = votesOf(picks);
    return picks.stream()
        .filter(pick -> votes.containsKey(pick.getId()))
        .collect(Collectors.toMap(DailyPick::getDay, pick -> rank(votes.get(pick.getId())).getFirst().memberId()));
  }

  /** 여러 날의 표를 한 번에 읽어 날(daily_pick id)별로 묶는다. */
  private Map<UUID, List<PickVote>> votesOf(List<DailyPick> picks) {
    List<UUID> ids = picks.stream().map(DailyPick::getId).toList();
    return pickVoteRepository.findAllByDailyPickIdInOrderByCreatedAtAsc(ids)
        .stream()
        .collect(Collectors.groupingBy(PickVote::getDailyPickId));
  }

  /** 그날 질문의 글. */
  private String questionOf(DailyPick pick) {
    return pickQuestionRepository.findById(pick.getQuestionId()).map(PickQuestion::getBody).orElseThrow();
  }

  /** 여러 날의 질문 글을 한 번에. */
  private Map<UUID, String> questionsOf(List<DailyPick> picks) {
    List<UUID> ids = picks.stream().map(DailyPick::getQuestionId).filter(Objects::nonNull).distinct().toList();
    return pickQuestionRepository.findAllById(ids)
        .stream()
        .collect(Collectors.toMap(PickQuestion::getId, PickQuestion::getBody, (first, second) -> first));
  }

  /** 가족 시간대의 오늘. 자정이 지나면 새 질문이 되는 기준이다. */
  private LocalDate today(UUID familyId) {
    return LocalDate.ofInstant(Instant.now(clock), ZoneId.of(familyService.findFamily(familyId).getTimezone()));
  }

  private static String blankToNull(String value) {
    if (value == null || value.isBlank()) {
      return null;
    }
    return value.strip();
  }
}
