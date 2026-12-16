package com.osondoson.server.domain.legal;

import com.osondoson.server.global.security.CurrentUserId;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** 약관 API. */
@RestController
@RequiredArgsConstructor
public class LegalController {

  private final ConsentService consentService;

  /** GET /api/v1/legal/{terms|privacy}. 로그인 전에도 읽을 수 있다(SecurityConfig 공개 경로). 가입 전에 보여 줘야 해서다. */
  @GetMapping("/api/v1/legal/{document}")
  public LegalDocumentResponse document(@PathVariable String document) {
    return consentService.document(document);
  }

  /** POST /api/v1/me/consents. 만 14세 확인이 false면 검증에서 400. 204. */
  @PostMapping("/api/v1/me/consents")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  public void agree(@CurrentUserId UUID userId, @Valid @RequestBody ConsentRequest request) {
    consentService.agree(userId, request);
  }
}
