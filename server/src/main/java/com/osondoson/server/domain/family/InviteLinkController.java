package com.osondoson.server.domain.family;

import com.osondoson.server.domain.app.AppReleaseProperties;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.Map;
import lombok.RequiredArgsConstructor;
import org.springframework.http.CacheControl;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RestController;

/**
 * 초대 링크의 공개 쪽. 로그인 없이 열린다(SecurityConfig 공개 경로).
 *
 * <p>링크를 눌렀을 때 일어나는 일:
 * 1. 앱이 깔려 있고 App Links 확인이 끝났으면 안드로이드가 이 서버를 거치지 않고 앱을 바로 연다.
 *    확인에 쓰는 파일이 assetLinks()의 /.well-known/assetlinks.json이다.
 * 2. 앱이 없거나 카카오톡 안 브라우저처럼 App Links를 따르지 않는 곳에서 열면 landing()의 안내 페이지가 뜬다.
 *    "앱에서 열기"는 intent:// 주소라 앱이 있으면 앱이 열리고, 없으면 browser_fallback_url(APK 내려받기)로 간다.
 *
 * <p>안내 페이지에는 가족 이름을 넣지 않는다. 로그인하지 않은 누구나 볼 수 있는 페이지라서다. 가족 이름은 앱에서 로그인한 뒤 preview로만 보여 준다.
 */
@RestController
@RequiredArgsConstructor
public class InviteLinkController {

  private final InviteProperties inviteProperties;
  private final AppReleaseProperties appReleaseProperties;

  /**
   * GET /i/{token}. 앱이 열리지 않았을 때 보이는 안내 페이지(HTML).
   * 토큰이 모양에 맞을 때만 페이지 안에 넣는다. 아무 글자나 HTML에 넣으면 스크립트를 끼워 넣을 틈이 생기기 때문이다.
   * 토큰이 진짜인지, 만료됐는지는 여기서 보지 않는다. 앱에서 preview를 부를 때 확인하고 알맞은 화면을 띄운다.
   */
  @GetMapping(value = "/i/{token}", produces = "text/html;charset=UTF-8")
  public ResponseEntity<String> landing(@PathVariable String token) {
    boolean validShape = FamilyInviteService.TOKEN_PATTERN.matcher(token).matches();
    String downloadUrl = appReleaseProperties.downloadUrl();
    String html = page(validShape ? token : null, downloadUrl);
    return ResponseEntity.ok()
        .cacheControl(CacheControl.noStore())
        .body(html);
  }

  /**
   * GET /.well-known/assetlinks.json. 안드로이드가 앱을 설치하거나 업데이트할 때 한 번 받아 가서,
   * 이 도메인의 https 링크를 오손도손 앱이 열어도 되는지 확인한다(AndroidManifest의 autoVerify).
   * 인증서 지문이 비어 있으면 빈 목록을 준다. 그러면 확인이 실패하고 링크는 안내 페이지로 열린다.
   */
  @GetMapping(value = "/.well-known/assetlinks.json", produces = MediaType.APPLICATION_JSON_VALUE)
  public List<Map<String, Object>> assetLinks() {
    if (inviteProperties.androidCertSha256().isEmpty()) {
      return List.of();
    }
    return List.of(Map.of(
        "relation", List.of("delegate_permission/common.handle_all_urls"),
        "target", Map.of(
            "namespace", "android_app",
            "package_name", inviteProperties.androidPackage(),
            "sha256_cert_fingerprints", inviteProperties.androidCertSha256())));
  }

  /**
   * 안내 페이지 HTML. 템플릿 엔진을 따로 넣지 않고 문자열로 만든 이유: 페이지가 이것 하나뿐이고,
   * 끼워 넣는 값이 모양을 확인한 토큰과 운영자가 정한 내려받기 주소뿐이라서다.
   */
  private String page(String token, String downloadUrl) {
    boolean hasDownload = downloadUrl != null && !downloadUrl.isBlank();
    StringBuilder buttons = new StringBuilder();
    if (token != null) {
      buttons.append("<a class=\"btn primary\" href=\"")
          .append(escape(intentUrl(token, hasDownload ? downloadUrl : null)))
          .append("\">앱에서 열기</a>");
    }
    if (hasDownload) {
      buttons.append("<a class=\"btn\" href=\"").append(escape(downloadUrl)).append("\">앱 설치하기</a>");
    }
    String guide = token != null
        ? "앱을 설치했다면 이 페이지로 돌아와 앱에서 열기를 한 번 더 눌러 주세요."
        : "링크가 잘렸어요. 가족에게 링크를 다시 받아 주세요.";
    return """
        <!doctype html>
        <html lang="ko"><head><meta charset="utf-8">
        <meta name="viewport" content="width=device-width,initial-scale=1">
        <meta name="robots" content="noindex">
        <title>오손도손 가족 초대</title>
        <style>
        body{margin:0;font-family:Pretendard,-apple-system,sans-serif;background:#fff;color:#1f1d2b;
        display:flex;min-height:100vh;align-items:center;justify-content:center}
        main{max-width:360px;padding:24px;text-align:center}
        h1{font-size:22px;margin:0 0 8px}p{font-size:16px;line-height:1.5;color:#55536a;margin:0 0 24px}
        .btn{display:block;padding:14px;border-radius:999px;font-size:17px;font-weight:600;text-decoration:none;
        margin-bottom:12px;background:#f3f1ff;color:#5b4beb}.primary{background:#5b4beb;color:#fff}
        </style></head><body><main>
        <h1>가족 초대가 왔어요</h1>
        <p>%s</p>
        %s
        </main></body></html>
        """.formatted(guide, buttons);
  }

  /**
   * 크롬과 카카오톡 안 브라우저가 알아듣는 intent 주소. 앱이 있으면 앱의 /i/{token} 화면이 열리고,
   * 없으면 S.browser_fallback_url로 간다. 내려받기 주소가 없으면 fallback을 빼서 브라우저가 그 자리에 머문다.
   */
  private String intentUrl(String token, String fallbackUrl) {
    String host = inviteProperties.baseUrl().replaceFirst("^https?://", "");
    StringBuilder url = new StringBuilder("intent://")
        .append(host).append("/i/").append(token)
        .append("#Intent;scheme=https;package=").append(inviteProperties.androidPackage()).append(';');
    if (fallbackUrl != null) {
      url.append("S.browser_fallback_url=")
          .append(URLEncoder.encode(fallbackUrl, StandardCharsets.UTF_8)).append(';');
    }
    return url.append("end").toString();
  }

  private static String escape(String value) {
    return value.replace("&", "&amp;").replace("\"", "&quot;").replace("<", "&lt;").replace(">", "&gt;");
  }
}
