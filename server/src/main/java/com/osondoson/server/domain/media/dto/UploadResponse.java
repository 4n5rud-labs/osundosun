package com.osondoson.server.domain.media.dto;

import java.time.Instant;
import java.util.Map;
import java.util.UUID;

/**
 * 앱은 uploadUrl에 method(PUT)로 headers를 그대로 붙여 파일을 보낸 뒤,
 * mediaId를 사진 올리기나 위시 올리기에 넣는다. expiresAt이 지나면 다시 받아야 한다.
 */
public record UploadResponse(
    UUID mediaId,
    String uploadUrl,
    String method,
    Map<String, String> headers,
    Instant expiresAt,
    /** thumbSizeBytes를 보냈을 때만 있다. 같은 방법(PUT, thumbHeaders)으로 올린다. */
    String thumbUploadUrl,
    Map<String, String> thumbHeaders
) {
}
