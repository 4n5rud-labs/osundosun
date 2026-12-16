package com.osondoson.server.domain.album.dto;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public record PhotoDetailResponse(
    PhotoResponse photo,
    List<UUID> heartIds,
    List<CommentResponse> comments
) {

  public record CommentResponse(UUID id, UUID authorId, String body, Instant createdAt, boolean mine) {
  }
}
