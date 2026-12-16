/// 빌드할 때 넣는 설정값. 코드와 git에는 진짜 값을 두지 않는다(프로젝트 규칙: 키는 git에 넣지 않는다).
///
/// 넣는 법:
/// flutter run --dart-define-from-file=config/dart_defines.json
/// flutter build apk --release --dart-define-from-file=config/dart_defines.json
///
/// config/dart_defines.json은 .gitignore에 있고, 모양은 config/dart_defines.example.json에 있다.
/// PC에서는 레포 루트 secrets/app/dart_defines.json을 복사해 쓴다.
/// Spring의 application.properties에 ${ENV}로 받는 것과 같은 역할이다. 다른 점은 앱은 빌드할 때 값이 박힌다는 것이다.
abstract final class AppConfig {
  /// 서버 주소. 비어 있으면 가짜 저장소로만 돈다(테스트, 디자인 확인). 예: https://osondoson.togetherbros.uk
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// 카카오 네이티브 앱 키. 카카오 SDK 초기화에 쓴다. 서버 KAKAO_NATIVE_APP_KEY와 같은 값이다.
  static const kakaoNativeAppKey = String.fromEnvironment(
    'KAKAO_NATIVE_APP_KEY',
  );

  /// 구글 웹 클라이언트 ID. 구글 로그인의 serverClientId로 넘겨야 ID 토큰의 aud가 이 값이 되고,
  /// 서버(GOOGLE_CLIENT_IDS)가 그 토큰을 받아 준다. Android 클라이언트 ID가 아니다.
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  /// 설정의 오류 알리기 메일 주소.
  static const supportEmail = String.fromEnvironment('SUPPORT_EMAIL');
}
