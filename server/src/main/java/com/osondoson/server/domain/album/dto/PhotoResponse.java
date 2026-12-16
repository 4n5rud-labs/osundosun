package com.osondoson.server.domain.album.dto;

import java.time.Instant;
import java.util.UUID;

/** url은 1시간 동안 쓸 수 있는 내려받기 주소다. 앱은 사진 id로 캐시하고, 주소가 만료되면 목록을 다시 받는다. */
public record PhotoResponse(
    UUID id,
    String url,
    /** 목록 격자용 작은 사진 주소. 작은 사진이 없으면 url과 같다. */
    String thumbUrl,
    UUID uploaderId,
    Instant takenAt,
    String caption,
    String place,
    UUID folderId,
    long heartCount,
    boolean hearted,
    long commentCount,
    boolean mine
) {
}
