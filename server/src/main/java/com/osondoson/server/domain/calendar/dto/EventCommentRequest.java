package com.osondoson.server.domain.calendar.dto;

import com.osondoson.server.domain.calendar.entity.EventComment;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record EventCommentRequest(
    @NotBlank(message = "한마디를 입력해 주세요.")
    @Size(max = EventComment.BODY_MAX_LENGTH, message = "300자 이하로 입력해 주세요.")
    String body
) {
}
