package com.osondoson.server.domain.family.dto;

import com.osondoson.server.domain.family.entity.MemberNickname;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/**
 * 보낸 사람 것만 바꾼다. nickname이 비어 있으면 그 사람의 호칭을 지우고 본명으로 부른다.
 */
public record UpdateNicknamesRequest(
    @NotNull(message = "호칭 목록을 보내 주세요.")
    @Size(max = 50, message = "한 번에 50명까지 바꿀 수 있습니다.")
    List<@Valid Item> nicknames
) {

  public record Item(
      @NotNull(message = "누구의 호칭인지 보내 주세요.")
      UUID targetUserId,
      @Size(max = MemberNickname.NICKNAME_MAX_LENGTH, message = "호칭은 10자 이하로 입력해 주세요.")
      String nickname
  ) {
  }
}
