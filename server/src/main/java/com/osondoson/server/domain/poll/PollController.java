package com.osondoson.server.domain.poll;

import com.osondoson.server.domain.poll.dto.AddOptionRequest;
import com.osondoson.server.domain.poll.dto.CreatePollRequest;
import com.osondoson.server.domain.poll.dto.DecidePollRequest;
import com.osondoson.server.domain.poll.dto.NudgeResponse;
import com.osondoson.server.domain.poll.dto.PollListResponse;
import com.osondoson.server.domain.poll.dto.PollResponse;
import com.osondoson.server.domain.poll.dto.VoteRequest;
import com.osondoson.server.global.security.CurrentUserId;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 가족 투표 API(/api/v1/families/{familyId}/polls). 앱의 전체 탭 "가족 투표"에서 쓴다. */
@RestController
@RequestMapping("/api/v1/families/{familyId}/polls")
@RequiredArgsConstructor
public class PollController {

  private final PollService pollService;

  /** GET .../polls. 받는 중인 투표 먼저, 그다음 끝난 투표. */
  @GetMapping
  public PollListResponse getPolls(@CurrentUserId UUID userId, @PathVariable UUID familyId) {
    return pollService.getPolls(familyId, userId);
  }

  /** GET .../polls/{id}. 투표 상세(선택지, 누가 골랐는지, 아직 안 한 사람 계산용 구성원 목록). */
  @GetMapping("/{pollId}")
  public PollResponse getPoll(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID pollId) {
    return pollService.getPoll(familyId, userId, pollId);
  }

  /** POST .../polls. 투표를 열고 다른 가족에게 알린다. 201. */
  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public PollResponse create(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @Valid @RequestBody CreatePollRequest request) {
    return pollService.create(familyId, userId, request);
  }

  /** PUT .../polls/{id}/votes. 내 표를 통째로 바꾼다. PUT인 이유: 같은 요청을 여러 번 보내도 결과가 같다. */
  @PutMapping("/{pollId}/votes")
  public PollResponse vote(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @PathVariable UUID pollId,
      @Valid @RequestBody VoteRequest request) {
    return pollService.vote(familyId, userId, pollId, request);
  }

  /** POST .../polls/{id}/options. 선택지를 더한다. 201. */
  @PostMapping("/{pollId}/options")
  @ResponseStatus(HttpStatus.CREATED)
  public PollResponse addOption(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @PathVariable UUID pollId,
      @Valid @RequestBody AddOptionRequest request) {
    return pollService.addOption(familyId, userId, pollId, request);
  }

  /** POST .../polls/{id}/close. 만든 사람이 투표를 끝낸다. */
  @PostMapping("/{pollId}/close")
  public PollResponse close(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID pollId) {
    return pollService.close(familyId, userId, pollId);
  }

  /** POST .../polls/{id}/decide. 만든 사람이 결과를 정한다(동점이거나 표와 다르게 정할 수 있게). */
  @PostMapping("/{pollId}/decide")
  public PollResponse decide(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @PathVariable UUID pollId,
      @Valid @RequestBody DecidePollRequest request) {
    return pollService.decide(familyId, userId, pollId, request);
  }

  /** DELETE .../polls/{id}. 만든 사람이 투표를 지운다. 204. */
  @DeleteMapping("/{pollId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(@CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID pollId) {
    pollService.delete(familyId, userId, pollId);
  }

  /** POST .../polls/{id}/nudge. 아직 안 한 가족에게 알림을 보내고, 이번에 보낸 사람 목록을 돌려준다. */
  @PostMapping("/{pollId}/nudge")
  public NudgeResponse nudge(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID pollId) {
    return pollService.nudge(familyId, userId, pollId);
  }
}
