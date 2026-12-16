package com.osondoson.server.domain.album.dto;

import java.time.Instant;
import java.util.UUID;

/** 앨범 첫 화면, 버킷 해냈어요처럼 사진만 보여 주는 곳에 쓴다. */
public record PhotoThumb(UUID id, String url, Instant takenAt) {
}
