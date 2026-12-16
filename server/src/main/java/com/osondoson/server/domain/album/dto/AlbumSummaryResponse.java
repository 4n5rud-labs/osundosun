package com.osondoson.server.domain.album.dto;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * 앨범 첫 화면. today는 오늘의 한 장을 고른 사람만 들어 있고 가족 순서(들어온 순서)다.
 * oneYearAgo는 1년 전 오늘 찍은 사진이고, 없으면 photos가 비어 있다.
 */
public record AlbumSummaryResponse(
    long totalCount,
    LocalDate today,
    List<TodayPick> todayPicks,
    List<FolderResponse> folders,
    OneYearAgo oneYearAgo,
    List<YearItem> years
) {

  public record TodayPick(UUID memberId, PhotoThumb photo) {
  }

  public record OneYearAgo(LocalDate date, List<PhotoThumb> photos) {
  }

  public record YearItem(int year, long count) {
  }
}
