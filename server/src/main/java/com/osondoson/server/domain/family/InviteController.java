package com.osondoson.server.domain.family;

import com.osondoson.server.domain.family.dto.FamilyResponse;
import com.osondoson.server.domain.family.dto.InvitePreviewResponse;
import com.osondoson.server.global.security.CurrentUserId;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * 초대 링크를 받은 사람 쪽 API. 아직 그 가족의 구성원이 아니라 가족 경로 밖에 둔다.
 * 로그인이 필요하다. 링크를 누른 사람이 아직 로그인 전이면 앱이 로그인부터 시키고 이 경로로 돌아온다.
 * 로그인 없이 열리는 안내 페이지(/i/{token})는 InviteLinkController에 따로 있다.
 */
@RestController
@RequestMapping("/api/v1/invites")
@RequiredArgsConstructor
public class InviteController {

  private final FamilyInviteService familyInviteService;

  /** GET /api/v1/invites/{token}. 링크를 연 직후 "어느 가족으로 들어가는지" 확인 화면에 쓸 가족 이름과 인원을 돌려준다. */
  @GetMapping("/{token}")
  public InvitePreviewResponse preview(@CurrentUserId UUID userId, @PathVariable String token) {
    return familyInviteService.preview(token);
  }

  /** POST /api/v1/invites/{token}/accept. 가족에 들어가고 들어간 가족 정보를 돌려준다. 앱은 바로 그 가족의 홈으로 간다. */
  @PostMapping("/{token}/accept")
  public FamilyResponse accept(@CurrentUserId UUID userId, @PathVariable String token) {
    return familyInviteService.accept(token, userId);
  }
}
