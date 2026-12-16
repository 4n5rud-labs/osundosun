package com.osondoson.server.domain.family.dto;

import com.osondoson.server.domain.family.entity.FamilyInvite;
import java.time.Instant;

/**
 * 새 초대 링크. 앱은 url을 공유 시트로 그대로 보내고, expiresAt으로 "내일 이 시각까지" 같은 남은 시간을 보여 준다.
 * token을 따로 주는 이유: 앱이 링크를 다시 조립하지 않고도 테스트나 디버그 화면에서 토큰만 비교할 수 있게 하려고다.
 */
public record InviteResponse(String token, String url, Instant expiresAt) {

  /** FamilyInviteService.issue가 부른다. url은 InviteProperties.linkFor로 만든 값을 받는다. */
  public static InviteResponse from(FamilyInvite invite, String url) {
    return new InviteResponse(invite.getToken(), url, invite.getExpiresAt());
  }
}
