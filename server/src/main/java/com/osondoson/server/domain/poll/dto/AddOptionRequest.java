package com.osondoson.server.domain.poll.dto;

import com.osondoson.server.domain.poll.entity.PollOption;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record AddOptionRequest(
    @NotBlank(message = "선택지를 입력해 주세요.")
    @Size(max = PollOption.LABEL_MAX_LENGTH, message = "선택지는 40자 이하로 입력해 주세요.")
    String label
) {
}
