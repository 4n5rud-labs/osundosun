package com.osondoson.server.domain.family;

import java.util.List;
import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * 초대 링크 설정. application.properties의 invite.* 값이다.
 *
 * <p>baseUrl: 링크 앞부분. 초대 응답의 url과 안드로이드 App Links 주소가 이 값으로 만들어진다.
 * 앱의 AndroidManifest에 적은 호스트와 같아야 링크를 눌렀을 때 앱이 바로 열린다.
 *
 * <p>androidPackage와 androidCertSha256: /.well-known/assetlinks.json에 그대로 나간다.
 * 안드로이드는 이 파일을 보고 "이 도메인의 링크를 이 앱이 열어도 된다"를 확인한다.
 * 인증서 지문은 APK를 서명한 키의 SHA-256이다. 비밀 값이 아니지만(APK에서 누구나 꺼낼 수 있다) 키마다 다르므로 환경변수로 받는다.
 * 비어 있으면 assetlinks.json이 빈 목록이 되고, 링크는 앱 대신 안내 페이지(InviteLinkController)로 열린다.
 */
@ConfigurationProperties("invite")
public record InviteProperties(
    String baseUrl,
    String androidPackage,
    List<String> androidCertSha256
) {

  public InviteProperties {
    if (baseUrl == null || baseUrl.isBlank()) {
      baseUrl = "https://osondoson.togetherbros.uk";
    }
    // 끝에 /가 붙어 있어도 링크가 "//i/"가 되지 않게 한다.
    while (baseUrl.endsWith("/")) {
      baseUrl = baseUrl.substring(0, baseUrl.length() - 1);
    }
    if (androidPackage == null || androidPackage.isBlank()) {
      androidPackage = "com.osondoson.app";
    }
    if (androidCertSha256 == null) {
      androidCertSha256 = List.of();
    }
    androidCertSha256 = androidCertSha256.stream()
        .map(String::trim)
        .filter(value -> !value.isEmpty())
        .toList();
  }

  /** 초대 응답과 안내 페이지가 쓰는 링크. 예: https://osondoson.togetherbros.uk/i/3q2-7wEXAMPLEtoken22 */
  public String linkFor(String token) {
    return baseUrl + "/i/" + token;
  }
}
