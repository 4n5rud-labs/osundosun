package com.osondoson.server.domain.poll.dto;

import java.util.List;

/** 받는 중인 투표(최근 만든 순) 다음에 끝난 투표(최근 끝난 순). */
public record PollListResponse(List<PollResponse> polls) {
}
