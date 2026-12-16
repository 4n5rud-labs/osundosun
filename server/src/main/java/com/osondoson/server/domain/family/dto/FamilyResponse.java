package com.osondoson.server.domain.family.dto;

import com.osondoson.server.domain.family.entity.FamilyRole;
import java.util.List;
import java.util.UUID;

/** 가족 화면 응답. myRole은 요청한 사람의 역할로, 앱이 "내보내기" 버튼을 보일지 정한다. */
public record FamilyResponse(
    UUID id,
    String name,
    String timezone,
    FamilyRole myRole,
    List<MemberResponse> members
) {
}
