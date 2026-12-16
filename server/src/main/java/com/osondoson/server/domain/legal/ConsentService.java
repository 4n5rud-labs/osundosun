package com.osondoson.server.domain.legal;

import com.osondoson.server.global.error.CustomException;
import java.io.IOException;
import java.io.InputStream;
import java.io.UncheckedIOException;
import java.nio.charset.StandardCharsets;
import java.time.Clock;
import java.time.Instant;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 약관 글과 동의. 약관 글은 jar 안의 resources/legal/*.md, 버전은 설정(legal.terms-version)에 둔다. 글을 DB에 두지 않은 이유: 바뀌는 일이 드물고, 코드 리뷰로 고친 이력을 남기기 쉽다. */
@Service
@RequiredArgsConstructor
public class ConsentService {

  private final UserConsentRepository userConsentRepository;
  private final LegalProperties legalProperties;
  private final Clock clock;

  /** LegalController.document가 부른다. slug는 terms나 privacy. 없으면 DOCUMENT_NOT_FOUND(404). */
  public LegalDocumentResponse document(String slug) {
    LegalDocument document = LegalDocument.fromSlug(slug)
        .orElseThrow(() -> new CustomException(LegalErrorCode.DOCUMENT_NOT_FOUND));
    String version = document == LegalDocument.TERMS
        ? legalProperties.termsVersion()
        : legalProperties.privacyVersion();
    return new LegalDocumentResponse(document.title(), version, read(document.resource()));
  }

  /** 지금 버전에 동의한 줄이 없으면 true. 로그인 응답(AuthService)이 이 값으로 앱에 동의 화면을 띄우게 한다. */
  @Transactional(readOnly = true)
  public boolean isConsentRequired(UUID userId) {
    return !userConsentRepository.existsByUserIdAndTermsVersionAndPrivacyVersion(
        userId, legalProperties.termsVersion(), legalProperties.privacyVersion());
  }

  /**
   * LegalController.agree가 부른다. 앱이 보여 준 버전이 지금 버전과 다르면 VERSION_OUTDATED(409): 사용자가 읽지 않은 글에 동의한 것으로 남지 않게 한다.
   * 이미 동의했으면 아무 일도 하지 않는다(두 번 눌러도 줄이 쌓이지 않음).
   */
  @Transactional
  public void agree(UUID userId, ConsentRequest request) {
    boolean current = legalProperties.termsVersion().equals(request.termsVersion())
        && legalProperties.privacyVersion().equals(request.privacyVersion());
    if (!current) {
      throw new CustomException(LegalErrorCode.VERSION_OUTDATED);
    }
    if (!isConsentRequired(userId)) {
      return;
    }
    userConsentRepository.save(UserConsent.agree(
        userId, request.termsVersion(), request.privacyVersion(), Instant.now(clock)));
  }

  /** 클래스패스의 약관 글을 읽는다. 없으면 배포 실수라 500으로 둔다. */
  private static String read(String resource) {
    try (InputStream in = new ClassPathResource(resource).getInputStream()) {
      return new String(in.readAllBytes(), StandardCharsets.UTF_8);
    } catch (IOException e) {
      throw new UncheckedIOException("Legal document missing: " + resource, e);
    }
  }
}
