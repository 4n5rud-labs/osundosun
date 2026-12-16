package com.osondoson.server.domain.memo.dto;

import com.osondoson.server.domain.memo.entity.Memo;
import com.osondoson.server.domain.memo.entity.MemoCategory;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/** audienceIds가 비면 가족 모두가 본다. 고르면 쓴 사람은 자동으로 들어간다. */
public record MemoRequest(
    @NotNull(message = "분류를 골라 주세요.")
    MemoCategory category,
    @NotBlank(message = "제목을 입력해 주세요.")
    @Size(max = Memo.TITLE_MAX_LENGTH, message = "제목은 30자 이하로 입력해 주세요.")
    String title,
    @NotNull(message = "내용을 보내 주세요.")
    @Size(max = Memo.CONTENT_MAX_LENGTH, message = "내용은 2,000자 이하로 입력해 주세요.")
    String content,
    boolean locked,
    @NotNull(message = "볼 사람 목록을 보내 주세요.")
    @Size(max = 50, message = "볼 사람이 너무 많습니다.")
    List<@NotNull UUID> audienceIds
) {
}
