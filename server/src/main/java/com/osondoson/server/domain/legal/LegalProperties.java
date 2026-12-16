package com.osondoson.server.domain.legal;

import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * 지금 받는 약관 버전. 글(resources/legal/*.md)을 고치면 버전도 올려야 다시 동의를 받는다.
 */
@ConfigurationProperties("legal")
public record LegalProperties(String termsVersion, String privacyVersion) {
}
