package com.osondoson.server.domain.album.dto;

import com.osondoson.server.domain.album.entity.PhotoComment;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record CommentRequest(
    @NotBlank(message = "댓글을 입력해 주세요.")
    @Size(max = PhotoComment.BODY_MAX_LENGTH, message = "300자 이하로 입력해 주세요.")
    String body
) {
}
