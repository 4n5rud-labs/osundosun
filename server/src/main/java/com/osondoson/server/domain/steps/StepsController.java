package com.osondoson.server.domain.steps;

import com.osondoson.server.domain.steps.dto.StepSettingsRequest;
import com.osondoson.server.domain.steps.dto.StepSettingsResponse;
import com.osondoson.server.domain.steps.dto.StepsTodayResponse;
import com.osondoson.server.domain.steps.dto.StepsWeekResponse;
import com.osondoson.server.domain.steps.dto.UploadStepsRequest;
import com.osondoson.server.global.security.CurrentUserId;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 함께 걷기 API. 업로드는 사람(/me), 오늘과 주간과 설정은 가족 아래에 둔다. 순위는 일부러 없다(기획 결정). */
@RestController
@RequiredArgsConstructor
public class StepsController {

  private final StepsService stepsService;

  /** 걸음 수는 사람에 붙어서 가족 경로 밖에 둔다. 나눌지는 가족마다 설정에서 정한다. */
  @PutMapping("/api/v1/me/steps")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void upload(@CurrentUserId UUID userId, @Valid @RequestBody UploadStepsRequest request) {
    stepsService.upload(userId, request);
  }

  /** GET .../steps/today. 오늘 가족 합계, 사람별 걸음, 여정 위치. */
  @GetMapping("/api/v1/families/{familyId}/steps/today")
  public StepsTodayResponse getToday(@CurrentUserId UUID userId, @PathVariable UUID familyId) {
    return stepsService.getToday(familyId, userId);
  }

  /** GET .../steps/week. 이번 주 월요일부터 일요일까지 날마다 가족 합계와 목표 달성 여부. */
  @GetMapping("/api/v1/families/{familyId}/steps/week")
  public StepsWeekResponse getWeek(@CurrentUserId UUID userId, @PathVariable UUID familyId) {
    return stepsService.getWeek(familyId, userId);
  }

  /** GET .../steps/settings. 가족 목표와 내 설정. */
  @GetMapping("/api/v1/families/{familyId}/steps/settings")
  public StepSettingsResponse getSettings(@CurrentUserId UUID userId, @PathVariable UUID familyId) {
    return stepsService.getSettings(familyId, userId);
  }

  /** PUT .../steps/settings. 가족 목표와 내 설정을 같이 바꾼다(설정 화면의 저장 버튼 하나). */
  @PutMapping("/api/v1/families/{familyId}/steps/settings")
  public StepSettingsResponse updateSettings(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @Valid @RequestBody StepSettingsRequest request) {
    return stepsService.updateSettings(familyId, userId, request);
  }
}
