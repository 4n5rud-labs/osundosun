package com.osondoson.server.domain.bucket.dto;

import com.osondoson.server.domain.bucket.entity.BucketItem;
import com.osondoson.server.domain.bucket.entity.BucketWhen;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/** 올리기와 고치기에 같이 쓴다. withIds가 비어 있으면 다 같이다. */
public record BucketRequest(
    @NotBlank(message = "뭘 같이 하고 싶은지 입력해 주세요.")
    @Size(max = BucketItem.TITLE_MAX_LENGTH, message = "40자 이하로 입력해 주세요.")
    String title,
    @NotNull(message = "함께할 사람 목록을 보내 주세요.")
    @Size(max = 50, message = "함께할 사람이 너무 많습니다.")
    List<@NotNull UUID> withIds,
    @NotNull(message = "언제 할지 골라 주세요.")
    BucketWhen when,
    @Size(max = BucketItem.WHEN_NOTE_MAX_LENGTH, message = "때는 20자 이하로 입력해 주세요.")
    String whenNote
) {
}
