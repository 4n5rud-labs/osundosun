package com.osondoson.server.domain.user.dto;

import com.osondoson.server.domain.user.entity.AppUser;
import com.osondoson.server.domain.user.entity.MascotColor;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/**
 * 보낸 것만 바꾼다. 이름과 색 중 하나는 있어야 한다.
 */
public record UpdateMeRequest(
    @Size(max = AppUser.NAME_MAX_LENGTH, message = "이름은 50자 이하로 입력해 주세요.")
    @Pattern(regexp = ".*\\S.*", message = "이름을 입력해 주세요.")
    String name,
    MascotColor color
) {

  /** 빈 요청({})을 400으로 막는다. 아무것도 안 바꾸는 요청을 성공으로 처리하면 앱 버그를 알아채기 어렵다. */
  @AssertTrue(message = "바꿀 이름이나 색을 보내 주세요.")
  public boolean isAnyField() {
    return name != null || color != null;
  }
}
