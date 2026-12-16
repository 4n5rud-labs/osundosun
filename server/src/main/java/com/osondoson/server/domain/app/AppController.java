package com.osondoson.server.domain.app;

import com.osondoson.server.global.security.CurrentUserId;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 앱 버전 확인, 기기 상태 보고, 가족 폰 상태 API. */
@RestController
@RequiredArgsConstructor
public class AppController {

  private final AppService appService;

  /**
   * GET /api/v1/app/version?current=1.2.0. 로그인 전에도 부른다(SecurityConfig 공개 경로).
   * 업데이트가 꼭 필요하면 앱이 로그인 화면보다 먼저 업데이트 화면으로 막는다. 스토어 없이 APK로 나눠 주기 때문에 이 API가 스토어의 강제 업데이트를 대신한다.
   */
  @GetMapping("/api/v1/app/version")
  public AppVersionResponse version(@RequestParam(required = false) String current) {
    return appService.version(current);
  }

  /** PUT /api/v1/me/device-report. 앱이 켜질 때마다 버전과 권한(알림, 걸음) 상태를 보낸다. 204. */
  @PutMapping("/api/v1/me/device-report")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void report(@CurrentUserId UUID userId, @Valid @RequestBody DeviceReportRequest request) {
    appService.report(userId, request);
  }

  /** GET .../families/{id}/devices. 가족 설정의 "가족 폰 상태". 부모님 폰에 알림이 꺼졌는지, 업데이트가 밀렸는지 자식이 보고 도와주려는 화면이다. */
  @GetMapping("/api/v1/families/{familyId}/devices")
  public MemberDeviceListResponse familyDevices(@PathVariable UUID familyId, @CurrentUserId UUID userId) {
    return appService.familyDevices(familyId, userId);
  }
}
