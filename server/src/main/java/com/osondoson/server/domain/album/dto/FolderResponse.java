package com.osondoson.server.domain.album.dto;

import com.osondoson.server.domain.album.entity.FolderKind;
import java.util.UUID;

/** coverUrl은 폴더에서 가장 최근에 찍은 사진이고, 빈 폴더면 null이다. */
public record FolderResponse(UUID id, String name, FolderKind kind, long photoCount, String coverUrl) {
}
