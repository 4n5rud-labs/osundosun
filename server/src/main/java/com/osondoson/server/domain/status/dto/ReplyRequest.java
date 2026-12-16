package com.osondoson.server.domain.status.dto;

import com.osondoson.server.domain.status.entity.StatusReaction;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record ReplyRequest(
    @NotBlank(message = "답장을 입력해 주세요.")
    @Size(max = StatusReaction.BODY_MAX_LENGTH, message = "답장은 40자 이하로 입력해 주세요.")
    String text
) {
}
