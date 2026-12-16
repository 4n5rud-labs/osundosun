package com.osondoson.server.domain.anniversary;

import com.osondoson.server.domain.anniversary.dto.AnniversaryListResponse;
import com.osondoson.server.domain.anniversary.dto.AnniversaryOccurrencesResponse;
import com.osondoson.server.domain.anniversary.dto.AnniversaryRequest;
import com.osondoson.server.domain.anniversary.dto.AnniversaryResponse;
import com.osondoson.server.domain.anniversary.dto.AnniversarySettingsRequest;
import com.osondoson.server.domain.anniversary.dto.AnniversarySettingsResponse;
import com.osondoson.server.global.security.CurrentUserId;
import jakarta.validation.Valid;
import java.time.YearMonth;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/**
 * 가족 기념일 API(/api/v1/families/{familyId}/anniversaries).
 * 경로 순서 주의: /occurrences와 /settings를 /{anniversaryId}보다 먼저 두어야 "settings"가 UUID로 읽히지 않는다.
 */
@RestController
@RequestMapping("/api/v1/families/{familyId}/anniversaries")
@RequiredArgsConstructor
public class AnniversaryController {

  private final AnniversaryService anniversaryService;

  /** GET .../anniversaries. 가까운 날부터. */
  @GetMapping
  public AnniversaryListResponse getUpcoming(@CurrentUserId UUID userId, @PathVariable UUID familyId) {
    return anniversaryService.getUpcoming(familyId, userId);
  }

  /** month는 2026-11처럼 보낸다. */
  @GetMapping("/occurrences")
  public AnniversaryOccurrencesResponse getOccurrences(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @RequestParam YearMonth month) {
    return anniversaryService.getOccurrences(familyId, userId, month);
  }

  /** GET .../anniversaries/settings. 내 알림 설정. */
  @GetMapping("/settings")
  public AnniversarySettingsResponse getSettings(@CurrentUserId UUID userId, @PathVariable UUID familyId) {
    return anniversaryService.getSettings(familyId, userId);
  }

  /** PUT .../anniversaries/settings. 내 알림 설정을 바꾼다. */
  @PutMapping("/settings")
  public AnniversarySettingsResponse updateSettings(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @Valid @RequestBody AnniversarySettingsRequest request) {
    return anniversaryService.updateSettings(familyId, userId, request);
  }

  /** GET .../anniversaries/{id}. */
  @GetMapping("/{anniversaryId}")
  public AnniversaryResponse getAnniversary(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID anniversaryId) {
    return anniversaryService.getAnniversary(familyId, userId, anniversaryId);
  }

  /** POST .../anniversaries. 201. */
  @PostMapping
  @ResponseStatus(HttpStatus.CREATED)
  public AnniversaryResponse create(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @Valid @RequestBody AnniversaryRequest request) {
    return anniversaryService.create(familyId, userId, request);
  }

  /** PUT .../anniversaries/{id}. */
  @PutMapping("/{anniversaryId}")
  public AnniversaryResponse update(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @PathVariable UUID anniversaryId,
      @Valid @RequestBody AnniversaryRequest request) {
    return anniversaryService.update(familyId, userId, anniversaryId, request);
  }

  /** DELETE .../anniversaries/{id}. 204. */
  @DeleteMapping("/{anniversaryId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void delete(
      @CurrentUserId UUID userId, @PathVariable UUID familyId, @PathVariable UUID anniversaryId) {
    anniversaryService.delete(familyId, userId, anniversaryId);
  }
}
