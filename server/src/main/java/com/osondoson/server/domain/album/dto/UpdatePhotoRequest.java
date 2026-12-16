package com.osondoson.server.domain.album.dto;

import com.osondoson.server.domain.album.entity.Photo;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;

/** 모든 칸을 보낸다(빈 칸은 지운다는 뜻). */
public record UpdatePhotoRequest(
    @NotNull(message = "찍은 때를 보내 주세요.")
    Instant takenAt,
    @Size(max = Photo.CAPTION_MAX_LENGTH, message = "한마디는 200자 이하로 입력해 주세요.")
    String caption,
    @Size(max = Photo.PLACE_MAX_LENGTH, message = "장소는 60자 이하로 입력해 주세요.")
    String place
) {
}
