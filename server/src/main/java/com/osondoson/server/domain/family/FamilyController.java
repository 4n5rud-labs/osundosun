package com.osondoson.server.domain.family;

import com.osondoson.server.domain.family.dto.CreateFamilyRequest;
import com.osondoson.server.domain.family.dto.CurrentInviteResponse;
import com.osondoson.server.domain.family.dto.FamilyResponse;
import com.osondoson.server.domain.family.dto.InviteResponse;
import com.osondoson.server.domain.family.dto.MyFamiliesResponse;
import com.osondoson.server.domain.family.dto.RenameFamilyRequest;
import com.osondoson.server.domain.family.dto.UpdateNicknamesRequest;
import com.osondoson.server.global.security.CurrentUserId;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/**
 * 가족 API(/api/v1/families). 가족 만들기, 조회, 이름 바꾸기, 호칭, 초대 링크, 내보내기, 나가기.
 * 가족 안의 콘텐츠(사진, 일정 등)는 각 도메인 컨트롤러가 /api/v1/families/{familyId}/... 아래에 둔다.
 */
@RestController
@RequestMapping("/api/v1/families")
@RequiredArgsConstructor
public class FamilyController {

  private final FamilyService familyService;
  private final FamilyInviteService familyInviteService;

  /** POST /api/v1/families. 가족을 만들고 만든 사람을 OWNER로 넣는다. 201과 함께 만든 가족을 돌려준다. */
  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public FamilyResponse create(
      @CurrentUserId UUID userId,
      @Valid @RequestBody CreateFamilyRequest request) {
    return familyService.create(userId, request);
  }

  /** GET /api/v1/families. 내가 속한 가족 목록. 앱은 가족이 없으면 "가족 만들기 또는 들어가기" 화면을, 여럿이면 가족 고르기를 띄운다. */
  @GetMapping
  public MyFamiliesResponse getMyFamilies(@CurrentUserId UUID userId) {
    return familyService.getMyFamilies(userId);
  }

  /** GET /api/v1/families/{id}. 가족 정보와 구성원 목록. 구성원 호칭은 요청한 사람 기준으로 채운다. */
  @GetMapping("/{familyId}")
  public FamilyResponse getFamily(@CurrentUserId UUID userId, @PathVariable UUID familyId) {
    return familyService.getFamily(familyId, userId);
  }

  /** PATCH /api/v1/families/{id}. 가족 이름을 바꾸고 바뀐 가족을 돌려준다. */
  @PatchMapping("/{familyId}")
  public FamilyResponse rename(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @Valid @RequestBody RenameFamilyRequest request) {
    return familyService.rename(familyId, userId, request);
  }

  /** PUT /api/v1/families/{id}/nicknames. 내가 다른 구성원을 부를 호칭을 여러 명 한꺼번에 바꾼다(호칭 화면의 저장 버튼 한 번). */
  @PutMapping("/{familyId}/nicknames")
  public FamilyResponse updateNicknames(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @Valid @RequestBody UpdateNicknamesRequest request) {
    return familyService.updateNicknames(familyId, userId, request);
  }

  /** GET /api/v1/families/{id}/invites/current. 초대 화면을 다시 열었을 때 지금 링크와 그 링크로 들어온 사람을 돌려준다. */
  @GetMapping("/{familyId}/invites/current")
  public CurrentInviteResponse currentInvite(@CurrentUserId UUID userId, @PathVariable UUID familyId) {
    return familyInviteService.current(familyId, userId);
  }

  /** POST /api/v1/families/{id}/invites. 새 초대 링크(24시간)를 받는다. 이전 링크는 바로 무효가 된다. */
  @PostMapping("/{familyId}/invites")
  @ResponseStatus(HttpStatus.CREATED)
  public InviteResponse issueInvite(@CurrentUserId UUID userId, @PathVariable UUID familyId) {
    return familyInviteService.issue(familyId, userId);
  }

  /** DELETE /api/v1/families/{id}/members/{userId}. 만든 사람이 구성원을 내보낸다. 204. */
  @DeleteMapping("/{familyId}/members/{memberUserId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void removeMember(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @PathVariable UUID memberUserId) {
    familyService.removeMember(familyId, userId, memberUserId);
  }

  /**
   * POST /api/v1/families/{id}/leave. 내가 가족에서 나간다. 204.
   * DELETE가 아니라 POST인 이유: 지우는 대상이 가족이 아니라 "내 구성원 자격"이라, DELETE /families/{id}로 쓰면 가족 삭제로 읽힌다.
   */
  @PostMapping("/{familyId}/leave")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void leave(@CurrentUserId UUID userId, @PathVariable UUID familyId) {
    familyService.leave(familyId, userId);
  }
}
