import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../api/api_client.dart';
import '../api/token_store.dart';
import 'steps_sync.dart';

/// 함께 걷기 걸음을 앱을 안 열어도 올린다. 안드로이드 WorkManager로 한 시간쯤마다 한 번 깨어나 [StepsSync.upload]를 부른다.
///
/// 왜 필요한가: 예전에는 앱을 열 때만 올려서, 부모님이 며칠 앱을 안 열면 가족 합계와 순서가 그만큼 비었다.
///
/// 어떻게 도나(Spring으로 치면 @Scheduled 작업이 따로 뜬 JVM에서 도는 것과 비슷하다):
/// - [schedule]이 주기 작업을 등록한다. 이미 있으면 그대로 둔다(keep). 폰을 껐다 켜도 WorkManager가 다시 잡는다.
/// - 때가 되면 안드로이드가 앱 화면 없이 Dart 엔진만 띄워 [stepsBackgroundDispatcher]를 부른다.
///   이 엔진은 앱과 메모리를 나누지 않는다. 그래서 Riverpod 없이 토큰 저장소와 ApiClient를 직접 만든다.
/// - 인터넷이 될 때만 돈다(NetworkType.connected). 실패하면 다음 주기에 다시 한다(서버가 7일치를 덮어쓰므로 빠짐이 없다).
///
/// 토큰을 둘이 같이 쓰는 문제:
/// 서버는 리프레시 토큰을 쓸 때마다 바꾸고, 바뀐 옛 토큰이 30초 뒤에 다시 오면 탈취로 보고 세션을 끊는다.
/// 앱과 백그라운드 작업이 거의 같은 때에 갱신하면 한쪽이 옛 토큰을 들고 남을 수 있다. 그래서
/// 1. 앱이 화면에 떠 있는 동안([markForeground])은 백그라운드 작업이 아무것도 하지 않는다. 앱이 열릴 때 어차피 걸음을 올린다.
/// 2. 앱은 401을 받으면 토큰을 저장소에서 다시 읽는다(AuthInterceptor, TokenStore.reload). 백그라운드가 바꿔 둔 토큰을 쓰게.
/// 3. 백그라운드 작업은 갱신이 실패해도 토큰을 지우지 않는다. 로그아웃 판단은 앱에 맡긴다.
///
/// Health Connect는 Android 14부터 백그라운드에서 읽으려면 따로 권한(READ_HEALTH_DATA_IN_BACKGROUND)이 있어야 한다.
/// 권한이 없으면 읽기가 실패하고 작업은 조용히 끝난다. 권한은 StepsSync.requestPermission이 같이 묻는다.
///
/// 쓰는 곳: DeviceSync(로그인한 채 앱을 열 때 등록), SessionController(로그아웃, 탈퇴 때 취소), app.dart(앞에 떠 있는지 표시).
class StepsBackground {
  StepsBackground._();

  static const _uniqueName = 'osondoson.steps.upload';
  static const _foregroundKey = 'steps_bg_foreground_at';

  /// 주기. WorkManager의 최소값은 15분이다. 걸음은 몇 분 단위로 볼 일이 없고 배터리를 아끼려고 한 시간으로 둔다.
  static const frequency = Duration(hours: 1);

  /// 앱이 화면에 떠 있다고 기록한 뒤 이 시간이 지나면, 앱이 비정상 종료된 것으로 보고 무시한다.
  static const _foregroundTtl = Duration(minutes: 30);

  static bool _initialized = false;

  /// 주기 작업 등록. 여러 번 불러도 하나만 남는다. 실패해도 앱은 그대로 쓴다(앱을 열 때 올리기는 계속 된다).
  static Future<void> schedule() async {
    try {
      await _ensureInitialized();
      await Workmanager().registerPeriodicTask(
        _uniqueName,
        _uniqueName,
        frequency: frequency,
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
    } catch (error) {
      debugPrint('걸음 백그라운드 등록 실패: $error');
    }
  }

  /// 로그아웃, 탈퇴 때. 다른 사람이 같은 폰으로 로그인하기 전에 멈춘다.
  static Future<void> cancel() async {
    try {
      await _ensureInitialized();
      await Workmanager().cancelByUniqueName(_uniqueName);
    } catch (error) {
      debugPrint('걸음 백그라운드 취소 실패: $error');
    }
  }

  /// 앱이 화면에 떠 있는지 표시한다. app.dart가 수명 주기마다 부른다.
  static Future<void> markForeground(bool foreground) async {
    try {
      final prefs = SharedPreferencesAsync();
      if (foreground) {
        await prefs.setInt(
          _foregroundKey,
          DateTime.now().millisecondsSinceEpoch,
        );
      } else {
        await prefs.remove(_foregroundKey);
      }
    } catch (_) {
      // 표시를 못 해도 큰 문제는 아니다(위 1번 보호만 약해진다).
    }
  }

  static Future<bool> _appInForeground() async {
    final at = await SharedPreferencesAsync().getInt(_foregroundKey);
    if (at == null) {
      return false;
    }
    final since = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(at),
    );
    return since < _foregroundTtl;
  }

  static Future<void> _ensureInitialized() async {
    if (_initialized) {
      return;
    }
    await Workmanager().initialize(stepsBackgroundDispatcher);
    _initialized = true;
  }

  /// 백그라운드 작업 한 번. 돌려주는 값은 WorkManager에 알릴 성공 여부인데, 늘 true를 준다.
  /// false를 주면 WorkManager가 곧바로 다시 시도하는데, 걸음은 다음 주기에 7일치를 다시 올리므로 서두를 이유가 없다.
  @visibleForTesting
  static Future<bool> runOnce({
    TokenStore? store,
    StepsSync Function(ApiClient api)? stepsOf,
  }) async {
    if (!useApi || await _appInForeground()) {
      return true;
    }
    final tokens = store ?? SecureTokenStore();
    if (await tokens.read() == null) {
      return true;
    }
    final api = buildApiClient(
      store: tokens,
      // 위 3번: 백그라운드에서는 로그아웃 처리를 하지 않는다.
      onSignedOut: () {},
      clearOnSignOut: false,
    );
    try {
      await (stepsOf ?? StepsSync.new)(api).upload();
    } catch (error) {
      debugPrint('걸음 백그라운드 올리기 실패: $error');
    }
    return true;
  }
}

/// WorkManager가 부르는 입구. 앱 코드에서 직접 부르지 않는다.
/// vm:entry-point가 없으면 릴리스 빌드에서 쓰이지 않는 함수로 보고 지워 버린다.
@pragma('vm:entry-point')
void stepsBackgroundDispatcher() {
  Workmanager().executeTask((task, input) async {
    WidgetsFlutterBinding.ensureInitialized();
    return StepsBackground.runOnce();
  });
}
