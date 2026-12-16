package com.osondoson.server.domain.family.dto;

import com.osondoson.server.domain.family.entity.FamilyRole;
import com.osondoson.server.domain.user.entity.MascotColor;
import java.time.Instant;
import java.util.UUID;

/**
 * nickname은 "지금 보는 사람"이 정한 호칭이다. 정하지 않았으면 null이고, 앱은 그때 realName을 보여 준다.
 */
public record MemberResponse(
    UUID userId,
    String realName,
    String nickname,
    MascotColor color,
    FamilyRole role,
    Instant joinedAt,
    boolean me
) {
}
