package com.osondoson.server.domain.album.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/** folderId를 비우면 폴더 없이 앨범에만 들어간다. */
public record UploadPhotosRequest(
    @NotEmpty(message = "사진을 한 장 이상 골라 주세요.")
    @Size(max = 30, message = "한 번에 30장까지 올릴 수 있습니다.")
    List<@Valid PhotoInput> photos,
    UUID folderId
) {
}
