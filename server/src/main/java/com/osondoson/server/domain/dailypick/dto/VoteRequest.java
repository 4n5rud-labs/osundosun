package com.osondoson.server.domain.dailypick.dto;

import com.osondoson.server.domain.dailypick.entity.PickVote;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.UUID;

/** 나를 골라도 된다. 이유는 비워도 된다. */
public record VoteRequest(
    @NotNull(message = "한 명을 골라 주세요.")
    UUID memberId,
    @Size(max = PickVote.REASON_MAX_LENGTH, message = "이유는 100자 이하로 입력해 주세요.")
    String reason
) {
}
