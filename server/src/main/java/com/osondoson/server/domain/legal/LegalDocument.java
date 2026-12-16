package com.osondoson.server.domain.legal;

import java.util.Arrays;
import java.util.Optional;

/** 약관 종류와 경로의 slug, 화면 제목, 글 파일 위치. */
public enum LegalDocument {
  TERMS("terms", "서비스 이용약관", "legal/terms.md"),
  PRIVACY("privacy", "개인정보 수집과 이용", "legal/privacy.md");

  private final String slug;
  private final String title;
  private final String resource;

  LegalDocument(String slug, String title, String resource) {
    this.slug = slug;
    this.title = title;
    this.resource = resource;
  }

  public String title() {
    return title;
  }

  public String resource() {
    return resource;
  }

  /** 경로의 slug로 찾는다. valueOf를 쓰지 않는 이유: 경로는 소문자(terms)이고, 없는 값이면 예외 대신 404로 돌려주려는 것이다. */
  public static Optional<LegalDocument> fromSlug(String slug) {
    return Arrays.stream(values())
        .filter(document -> document.slug.equals(slug))
        .findFirst();
  }
}
