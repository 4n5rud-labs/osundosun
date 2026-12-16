package com.osondoson.server.domain.legal;

/**
 * body는 마크다운이다. 앱은 제목(#)과 문단만 그린다.
 */
public record LegalDocumentResponse(String title, String version, String body) {
}
