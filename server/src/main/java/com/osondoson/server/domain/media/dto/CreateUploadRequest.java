package com.osondoson.server.domain.media.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Positive;

public record CreateUploadRequest(
    @NotBlank(message = "파일 형식을 보내 주세요.")
    String contentType,
    @Positive(message = "파일 크기를 보내 주세요.")
    long sizeBytes,
    /** 목록용 작은 사진(JPEG, 긴 변 480px쯤)도 올리면 크기를 보낸다. 없으면 비운다. */
    @Positive(message = "작은 사진 크기를 보내 주세요.")
    Long thumbSizeBytes
) {
}
