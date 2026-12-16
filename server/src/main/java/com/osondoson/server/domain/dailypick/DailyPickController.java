package com.osondoson.server.domain.dailypick;

import com.osondoson.server.domain.dailypick.dto.PickHistoryResponse;
import com.osondoson.server.domain.dailypick.dto.PickResultResponse;
import com.osondoson.server.domain.dailypick.dto.TodayPickResponse;
import com.osondoson.server.domain.dailypick.dto.VoteRequest;
import com.osondoson.server.global.security.CurrentUserId;
import jakarta.validation.Valid;
import java.time.LocalDate;
import java.time.YearMonth;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** 오늘의 한 명 API(/api/v1/families/{familyId}/daily-pick). 홈 화면의 중심 기능이다. */
@RestController
@RequestMapping("/api/v1/families/{familyId}/daily-pick")
@RequiredArgsConstructor
public class DailyPickController {

  private final DailyPickService dailyPickService;

  /**
   * GET .../daily-pick/today. 오늘의 질문과 몇 명이 골랐는지. 내가 골랐으면 지금 1등도 준다.
   * GET인데 데이터를 만들 수 있다(그날 처음 연 사람이 질문을 정한다). 앱이 따로 "질문 열기" 요청을 보내지 않게 하려는 것이다.
   */
  @GetMapping("/today")
  public TodayPickResponse getToday(@CurrentUserId UUID userId, @PathVariable UUID familyId) {
    return dailyPickService.getToday(familyId, userId);
  }

  /** 고르기와 바꾸기가 같다. */
  @PutMapping("/today/vote")
  public TodayPickResponse vote(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @Valid @RequestBody VoteRequest request) {
    return dailyPickService.vote(familyId, userId, request);
  }

  /** GET .../daily-pick/results/{date}. 그날 결과(누가 누구를 골랐는지, 이유). */
  @GetMapping("/results/{date}")
  public PickResultResponse getResult(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable LocalDate date) {
    return dailyPickService.getResult(familyId, userId, date);
  }

  /** GET .../daily-pick/history?month=. 지난 결과 화면. 그달 날마다 1등과 사람별 뽑힌 횟수. */
  @GetMapping("/history")
  public PickHistoryResponse getHistory(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @RequestParam YearMonth month) {
    return dailyPickService.getHistory(familyId, userId, month);
  }
}
