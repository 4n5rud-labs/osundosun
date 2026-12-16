package com.osondoson.server.domain.export;

import com.osondoson.server.global.security.CurrentUserId;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

/** 가족 기록 내려받기 API. */
@RestController
@RequiredArgsConstructor
public class FamilyExportController {

  private final FamilyExportService familyExportService;

  /**
   * GET .../families/{id}/export. 파일을 서버가 묶어 주지 않고 주소 목록을 돌려준다.
   * 서버에서 zip을 만들면 사진이 많을 때 메모리와 시간이 크게 들고(e2-micro 1GB), presigned 주소면 앱이 저장소에서 바로 받는다.
   */
  @GetMapping("/api/v1/families/{familyId}/export")
  public FamilyExportResponse export(@CurrentUserId UUID userId, @PathVariable UUID familyId) {
    return familyExportService.export(familyId, userId);
  }

  /**
   * POST .../families/{id}/export/photo-urls. 내려받기 도중 주소가 만료될 때 남은 사진의 새 주소를 200장씩 받는다.
   * 첫 응답의 주소는 1시간짜리라, 사진이 수천 장이면 느린 데이터에서는 다 받기 전에 만료된다. 그래서 다시 받을 길을 둔다.
   * GET이 아니라 POST인 이유: id 200개를 쿼리 문자열에 넣으면 주소 길이 제한에 걸린다.
   */
  @PostMapping("/api/v1/families/{familyId}/export/photo-urls")
  public ExportPhotoUrlsResponse photoUrls(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @Valid @RequestBody ExportPhotoUrlsRequest request) {
    return familyExportService.photoUrls(familyId, userId, request.photoIds());
  }
}
