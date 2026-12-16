package com.osondoson.server.domain.wish.dto;

import java.util.List;
import java.util.UUID;

/** 위시리스트 첫 화면. 지금 구성원 모두가 들어오고, 올린 게 없으면 0이다. */
public record WishCountsResponse(List<Item> members) {

  public record Item(UUID userId, long count) {
  }
}
