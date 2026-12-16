package com.osondoson.server.domain.poll.dto;

import com.osondoson.server.domain.poll.entity.Poll;
import com.osondoson.server.domain.poll.entity.PollOption;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;

/** deadline이 비어 있으면 마감 없이 받는다. */
public record CreatePollRequest(
    @NotBlank(message = "무엇을 물어볼지 입력해 주세요.")
    @Size(max = Poll.QUESTION_MAX_LENGTH, message = "질문은 60자 이하로 입력해 주세요.")
    String question,
    @NotNull(message = "선택지를 보내 주세요.")
    @Size(min = 2, max = 10, message = "선택지는 2개에서 10개까지 넣어 주세요.")
    List<
        @NotBlank(message = "빈 선택지가 있습니다.")
        @Size(max = PollOption.LABEL_MAX_LENGTH, message = "선택지는 40자 이하로 입력해 주세요.")
        String> options,
    boolean multiple,
    boolean allowAdd,
    Instant deadline
) {
}
