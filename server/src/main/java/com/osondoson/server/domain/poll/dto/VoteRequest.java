package com.osondoson.server.domain.poll.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/** 내 표를 이 선택지들로 바꾼다. 빈 목록이면 표를 거둔다. */
public record VoteRequest(
    @NotNull(message = "고른 선택지를 보내 주세요.")
    @Size(max = 20, message = "선택지가 너무 많습니다.")
    List<@NotNull UUID> optionIds
) {
}
