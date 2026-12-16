package com.osondoson.server.domain.app;

/**
 * current를 보내지 않으면 updateAvailable과 updateRequired는 false다.
 */
public record AppVersionResponse(
    String latestVersion,
    String minVersion,
    String downloadUrl,
    String releaseNotes,
    boolean updateAvailable,
    boolean updateRequired
) {
}
