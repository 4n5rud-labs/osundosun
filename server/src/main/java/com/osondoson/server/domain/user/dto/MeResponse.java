package com.osondoson.server.domain.user.dto;

import com.osondoson.server.domain.user.entity.AppUser;
import com.osondoson.server.domain.user.entity.MascotColor;
import com.osondoson.server.domain.user.entity.UserStatus;
import java.util.UUID;

/**
 * consentRequired가 true면 앱은 약관 동의 화면부터 띄운다(처음 가입했거나 약관 버전이 바뀌었을 때).
 */
public record MeResponse(UUID id, String name, UserStatus status, MascotColor color, boolean consentRequired) {

  /** 엔티티와 동의 필요 여부로 응답을 만든다. */
  public static MeResponse of(AppUser user, boolean consentRequired) {
    return new MeResponse(user.getId(), user.getName(), user.getStatus(), user.getColor(), consentRequired);
  }
}
