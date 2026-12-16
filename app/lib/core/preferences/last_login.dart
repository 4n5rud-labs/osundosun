import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 로그인에 쓴 방법. 서버 로그인 경로의 provider 이름(/auth/login/{kakao|google})과 같다.
enum LoginMethod {
  kakao('카카오'),
  google('Google');

  const LoginMethod(this.label);

  final String label;
}

/// 지난번에 쓴 로그인 방법을 폰에 기억한다(결정 2026-11-04, 시작 화면에 보여 주기).
///
/// 왜 필요한가: 부모님은 카카오로 했는지 구글로 했는지 잊기 쉽고, 다른 쪽으로 들어가면
/// 서버는 새 계정을 만들어 가족이 비어 보인다. 시작 화면에 "지난번에는 카카오로 들어왔어요"를 적어 막는다.
///
/// 폰에만 저장하는 이유: 로그인 전이라 서버에 물어볼 수 없다. 로그아웃해도 지우지 않는다(다음 로그인에 쓰려고).
/// 앱을 지우면 같이 지워진다. 저장소를 못 쓰는 환경(위젯 테스트 등)에서는 조용히 null로 둔다.
class LastLoginController extends AsyncNotifier<LoginMethod?> {
  static const _key = 'last_login_method';

  final _prefs = SharedPreferencesAsync();

  @override
  Future<LoginMethod?> build() async {
    try {
      final saved = await _prefs.getString(_key);
      return LoginMethod.values
          .where((method) => method.name == saved)
          .firstOrNull;
    } catch (_) {
      return null;
    }
  }

  /// 로그인에 성공한 뒤 부른다. 쓰는 곳: start_screen.
  Future<void> remember(LoginMethod method) async {
    state = AsyncData(method);
    try {
      await _prefs.setString(_key, method.name);
    } catch (_) {
      // 기억하지 못해도 로그인 자체는 이어 간다.
    }
  }
}

/// 쓰는 곳: start_screen(지난번 방법 안내와 기억하기).
final lastLoginProvider =
    AsyncNotifierProvider<LastLoginController, LoginMethod?>(
      LastLoginController.new,
    );
