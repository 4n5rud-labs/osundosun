package com.osondoson.server.domain.app;

import java.util.List;

/** 가족 폰 상태 목록. */
public record MemberDeviceListResponse(List<MemberDeviceResponse> devices) {
}
