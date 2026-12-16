package com.osondoson.server.domain.album.dto;

import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/** folderId가 null이면 폴더에서 뺀다. */
public record MovePhotosRequest(
    @NotEmpty(message = "옮길 사진을 골라 주세요.")
    @Size(max = 200, message = "한 번에 200장까지 옮길 수 있습니다.")
    List<UUID> photoIds,
    UUID folderId
) {
}
