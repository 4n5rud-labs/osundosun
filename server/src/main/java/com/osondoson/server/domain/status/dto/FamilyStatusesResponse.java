package com.osondoson.server.domain.status.dto;

import java.util.List;

/** 나를 맨 앞에, 나머지는 가족에 들어온 순서대로. */
public record FamilyStatusesResponse(List<MemberStatusResponse> statuses) {
}
