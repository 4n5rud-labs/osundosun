import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/data/social_login.dart';
import '../device/push_service.dart';
import '../device/steps_background.dart';
import '../data/app_failure.dart';
import '../preferences/last_login.dart';
import 'api_client.dart';
import 'token_store.dart';

/// 로그인 상태와 지금 보고 있는 가족. 라우터와 가족 단위 API 리포지토리가 이 값을 본다.
class Session {
  const Session({required this.signedIn, this.familyId});

  /// 가짜 저장소로 돌 때. 로그인과 가족을 이미 고른 것으로 친다.
  static const fake = Session(signedIn: true, familyId: 'fake');
  static const signedOut = Session(signedIn: false);

  final bool signedIn;

  /// 아직 가족이 없으면(처음 가입) null. 가족 만들기나 링크로 들어가기를 마치면 채워진다.
  final String? familyId;
}

/// 앱을 켤 때 main()이 폰 저장소에서 읽은 값으로 덮어쓴다. 기본값은 가짜 모드다.
/// 동기로 둔 이유: 라우터가 첫 화면을 고를 때 기다리지 않게 하려고. 저장소는 main에서 한 번만 기다린다.
final initialSessionProvider = Provider<Session>((ref) => Session.fake);

/// 소셜 SDK. 테스트에서 가짜로 바꿔 끼운다.
final socialLoginProvider = Provider<SocialLogin>((ref) => SdkSocialLogin());

/// 로그인, 로그아웃, 가족 고르기. Spring Security의 SecurityContext에 로그인 처리 서비스를 붙인 것과 같다.
///
/// 쓰는 곳: start_screen(로그인), 라우터 redirect(로그인 안 됐으면 시작 화면), 가족 단위 API 리포지토리(familyId),
/// AuthInterceptor(토큰이 풀리면 [markSignedOut]).
class SessionController extends Notifier<Session> {
  static const familyKey = 'current_family_id';

  @override
  Session build() => ref.watch(initialSessionProvider);

  /// 소셜 로그인 뒤 서버 로그인까지 한다. 사용자가 창을 닫으면 false.
  /// 로그인 뒤 내 가족 목록을 불러 지난번에 보던 가족(없으면 첫 가족)을 고른다.
  Future<bool> signIn(LoginMethod method) async {
    final credential = await ref.read(socialLoginProvider).obtain(method);
    if (credential == null) {
      return false;
    }
    final store = ref.read(tokenStoreProvider);
    final body =
        await ref
                .read(apiClientProvider)
                .post(
                  '/api/v1/auth/login/${method.name}',
                  skipAuth: true,
                  body: {
                    'idToken': credential.idToken,
                    'nonce': credential.nonce,
                    'deviceId': await store.deviceId(),
                  },
                )
            as Json;
    await store.save(
      AuthTokens(
        accessToken: body['accessToken'] as String,
        refreshToken: body['refreshToken'] as String,
      ),
    );
    await ref.read(lastLoginProvider.notifier).remember(method);
    final familyId = await _pickFamily();
    state = Session(signedIn: true, familyId: familyId);
    return true;
  }

  /// 내 가족 목록에서 볼 가족을 다시 고른다. 가족을 나갔거나 내보내졌을 때 부른다.
  /// 돌려주는 값: 고른 가족 ID, 가족이 하나도 없으면 null.
  Future<String?> reloadFamily() async {
    final familyId = await _pickFamily();
    state = Session(signedIn: state.signedIn, familyId: familyId);
    return familyId;
  }

  /// 가족 바꾸기 시트, 가족 만들기, 링크로 들어가기가 부른다.
  /// state가 바뀌면 가족 단위 리포지토리 provider가 새로 만들어져 모든 화면이 새 가족 내용을 다시 불러온다.
  Future<void> selectFamily(String? familyId) async {
    await _saveFamilyId(familyId);
    state = Session(signedIn: state.signedIn, familyId: familyId);
  }

  /// 설정의 로그아웃. 서버에 리프레시 토큰을 버리게 알리고 폰의 토큰을 지운다.
  /// 서버 호출이 실패해도(인터넷 끊김) 폰에서는 로그아웃한다. 서버 토큰은 90일 뒤 저절로 죽는다.
  Future<void> signOut() async {
    final store = ref.read(tokenStoreProvider);
    final tokens = await store.read();
    if (tokens != null) {
      // 토큰을 지우기 전에 푸시 등록부터 푼다. 이 요청도 로그인이 필요해서다.
      await ref.read(pushServiceProvider).unregister(await store.deviceId());
      try {
        await ref
            .read(apiClientProvider)
            .post(
              '/api/v1/auth/logout',
              body: {'refreshToken': tokens.refreshToken},
            );
      } on AppFailure {
        // 위 설명대로 무시한다.
      }
    }
    await StepsBackground.cancel();
    await store.clear();
    await ref.read(socialLoginProvider).signOut();
    await _saveFamilyId(null);
    state = Session.signedOut;
  }

  /// 설정의 탈퇴하기. DELETE /me가 성공하면 서버가 리프레시 토큰을 모두 버리므로 logout은 부르지 않고 폰만 정리한다.
  /// 실패(인터넷 끊김 등)하면 AppFailure를 그대로 던져 화면이 알린다. 탈퇴는 되돌릴 수 없어 폰만 먼저 지우지 않는다.
  Future<void> withdraw() async {
    await ref.read(apiClientProvider).delete('/api/v1/me');
    await StepsBackground.cancel();
    await ref.read(tokenStoreProvider).clear();
    await ref.read(socialLoginProvider).signOut();
    await _saveFamilyId(null);
    state = Session.signedOut;
  }

  /// AuthInterceptor가 토큰을 이미 지운 뒤 부른다. 가족 ID는 남겨 둔다(다시 로그인하면 같은 가족을 보게).
  void markSignedOut() {
    unawaited(StepsBackground.cancel());
    state = Session(signedIn: false, familyId: state.familyId);
  }

  Future<String?> _pickFamily() async {
    final body = await ref.read(apiClientProvider).getJson('/api/v1/families');
    final ids = (body['families'] as List)
        .map((family) => (family as Json)['id'] as String)
        .toList();
    final saved = await _readFamilyId();
    final picked = ids.contains(saved) ? saved : ids.firstOrNull;
    await _saveFamilyId(picked);
    return picked;
  }

  static Future<String?> _readFamilyId() async {
    try {
      return await SharedPreferencesAsync().getString(familyKey);
    } catch (_) {
      return null;
    }
  }

  static Future<void> _saveFamilyId(String? familyId) async {
    try {
      final prefs = SharedPreferencesAsync();
      if (familyId == null) {
        await prefs.remove(familyKey);
      } else {
        await prefs.setString(familyKey, familyId);
      }
    } catch (_) {
      // 저장하지 못하면 다음에 켤 때 첫 가족을 본다. 그것으로 충분하다.
    }
  }

  /// main()이 runApp 전에 부른다. 토큰이 있으면 로그인된 것으로 시작한다(토큰이 죽었으면 첫 요청의 401에서 시작 화면으로 간다).
  static Future<Session> restore(TokenStore store) async {
    final tokens = await store.read();
    if (tokens == null) {
      return Session.signedOut;
    }
    return Session(signedIn: true, familyId: await _readFamilyId());
  }
}

final sessionProvider = NotifierProvider<SessionController, Session>(
  SessionController.new,
);

/// 가족 단위 API(/families/{familyId}/...) 경로를 만들기 전에 부른다. 아직 가족이 없으면(빈 문자열) GoneFailure를 던진다.
/// 서버에 "/families//..."를 보내 엉뚱한 400을 받는 것보다, 지워진 내용 화면을 보여 주는 편이 맞아서다.
/// 쓰는 곳: 기능별 Api 리포지토리.
String requireFamily(String familyId) {
  if (familyId.isEmpty) {
    throw const GoneFailure();
  }
  return familyId;
}

/// 가족 단위 Api 리포지토리 provider 안에서 부른다.
/// 가족 ID를 watch하므로 가족을 바꾸면 리포지토리가 새로 만들어지고, 그 리포지토리를 watch하는 화면 데이터도 모두 다시 불러온다.
/// Spring으로 치면 요청 스코프 빈처럼, 가족이 바뀔 때마다 새 빈을 받는 셈이다.
/// 돌려주는 값: 가족 ID. 가족이 없으면 빈 문자열이고, 그때 부르는 API는 404(GoneFailure)가 된다. 라우터가 그 전에 가족 만들기로 보낸다.
String watchFamilyId(Ref ref) =>
    ref.watch(sessionProvider.select((session) => session.familyId)) ?? '';
