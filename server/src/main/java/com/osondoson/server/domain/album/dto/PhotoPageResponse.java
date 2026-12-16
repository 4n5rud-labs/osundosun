package com.osondoson.server.domain.album.dto;

import java.util.List;

/** nextCursor가 null이면 마지막 쪽이다. */
public record PhotoPageResponse(List<PhotoResponse> photos, String nextCursor) {
}
