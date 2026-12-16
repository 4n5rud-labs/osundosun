package com.osondoson.server.domain.album.dto;

import com.osondoson.server.domain.album.entity.AlbumFolder;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record FolderRequest(
    @NotBlank(message = "폴더 이름을 입력해 주세요.")
    @Size(max = AlbumFolder.NAME_MAX_LENGTH, message = "20자 이하로 입력해 주세요.")
    String name
) {
}
