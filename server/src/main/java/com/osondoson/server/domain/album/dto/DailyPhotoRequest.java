package com.osondoson.server.domain.album.dto;

import jakarta.validation.constraints.NotNull;
import java.util.UUID;

public record DailyPhotoRequest(
    @NotNull(message = "사진을 골라 주세요.")
    UUID photoId
) {
}
