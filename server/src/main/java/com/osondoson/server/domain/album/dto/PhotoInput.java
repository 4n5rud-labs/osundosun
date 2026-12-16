package com.osondoson.server.domain.album.dto;

import com.osondoson.server.domain.album.entity.Photo;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.UUID;

/** takenAt은 사진 정보(EXIF)의 찍은 때. 없으면 비워 보내고, 서버가 올린 때로 둔다. */
public record PhotoInput(
    @NotNull(message = "올린 사진을 보내 주세요.")
    UUID mediaId,
    Instant takenAt,
    @Size(max = Photo.CAPTION_MAX_LENGTH, message = "한마디는 200자 이하로 입력해 주세요.")
    String caption,
    @Size(max = Photo.PLACE_MAX_LENGTH, message = "장소는 60자 이하로 입력해 주세요.")
    String place
) {
}
