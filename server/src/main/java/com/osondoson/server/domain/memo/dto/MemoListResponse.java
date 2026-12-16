package com.osondoson.server.domain.memo.dto;

import java.util.List;

/** 내가 볼 수 있는 메모만, 최근 고친 순서로. */
public record MemoListResponse(List<MemoResponse> memos) {
}
