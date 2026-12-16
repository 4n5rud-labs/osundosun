package com.osondoson.server.domain.family.dto;

import java.util.UUID;

/** 링크를 연 뒤 "김씨네로 들어가요" 확인 화면에 보여 줄 만큼만. */
public record InvitePreviewResponse(UUID familyId, String familyName, long memberCount) {
}
