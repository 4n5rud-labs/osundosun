package com.osondoson.server.domain.family.dto;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * 초대 화면을 다시 열었을 때의 상태. joinedUserIds는 이 링크로 들어와 지금도 구성원인 사람이다.
 * 쓸 수 있는 링크가 없으면 token, url, expiresAt이 비어 있고, 앱은 새 링크를 받는다.
 */
public record CurrentInviteResponse(String token, String url, Instant expiresAt, List<UUID> joinedUserIds) {
}
