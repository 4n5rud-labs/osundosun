package com.osondoson.server.domain.status.dto;

import com.osondoson.server.domain.status.entity.CurrentStatus;
import com.osondoson.server.domain.status.entity.StatusDuration;
import com.osondoson.server.domain.status.entity.StatusOption;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;

/** 상태를 통째로 바꾼다. options와 note가 모두 비면 상태를 지운 것과 같다. */
public record UpdateStatusRequest(
    @NotNull(message = "고른 상태를 보내 주세요.")
    @Size(max = 3, message = "상태는 묶음마다 하나씩, 세 개까지 고를 수 있습니다.")
    List<@NotNull StatusOption> options,
    @NotNull(message = "유지 시간을 골라 주세요.")
    StatusDuration duration,
    @Size(max = CurrentStatus.NOTE_MAX_LENGTH, message = "한마디는 40자 이하로 입력해 주세요.")
    String note
) {
}
