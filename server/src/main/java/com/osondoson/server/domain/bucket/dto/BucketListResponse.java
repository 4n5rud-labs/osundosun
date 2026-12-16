package com.osondoson.server.domain.bucket.dto;

import java.util.List;

/** 하고 싶어요(최근 올린 순) 다음에 해냈어요(최근 해낸 순). */
public record BucketListResponse(List<BucketResponse> items) {
}
