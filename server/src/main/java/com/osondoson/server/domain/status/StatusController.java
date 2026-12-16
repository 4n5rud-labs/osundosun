package com.osondoson.server.domain.status;

import com.osondoson.server.domain.status.dto.FamilyStatusesResponse;
import com.osondoson.server.domain.status.dto.MemberStatusResponse;
import com.osondoson.server.domain.status.dto.ReplyRequest;
import com.osondoson.server.domain.status.dto.UpdateStatusRequest;
import com.osondoson.server.global.security.CurrentUserId;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 내 상태 공유 API. 내 상태는 /me 아래, 가족 화면에서 보는 상태와 하트, 답장은 /families/{familyId} 아래에 둔다. */
@RestController
@RequiredArgsConstructor
public class StatusController {

  private final StatusService statusService;

  /** PUT /api/v1/me/status. 내 상태를 통째로 바꾸고 바뀐 상태를 돌려준다. 내가 속한 모든 가족에게 알림이 간다(10분 안에 다시 바꾸면 하나로 합친다, Notifier 참고). */
  @PutMapping("/api/v1/me/status")
  public MemberStatusResponse updateMyStatus(
      @CurrentUserId UUID userId, @Valid @RequestBody UpdateStatusRequest request) {
    return statusService.updateMyStatus(userId, request);
  }

  /** GET .../statuses. 가족 상태 화면. 나를 맨 앞에 둔다. */
  @GetMapping("/api/v1/families/{familyId}/statuses")
  public FamilyStatusesResponse getFamilyStatuses(
      @CurrentUserId UUID userId, @PathVariable UUID familyId) {
    return statusService.getFamilyStatuses(familyId, userId);
  }

  /** POST .../statuses/{memberId}/heart. 상태에 하트를 보낸다. 204. */
  @PostMapping("/api/v1/families/{familyId}/statuses/{memberId}/heart")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void sendHeart(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID memberId) {
    statusService.sendHeart(familyId, userId, memberId);
  }

  /** POST .../statuses/{memberId}/reply. 상태에 짧은 답장을 보낸다. 204. */
  @PostMapping("/api/v1/families/{familyId}/statuses/{memberId}/reply")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void sendReply(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @PathVariable UUID memberId,
      @Valid @RequestBody ReplyRequest request) {
    statusService.sendReply(familyId, userId, memberId, request.text());
  }
}
