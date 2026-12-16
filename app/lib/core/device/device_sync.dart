import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../api/api_client.dart';
import 'push_service.dart';
import 'steps_background.dart';
import 'steps_sync.dart';

/// 로그인한 폰이 서버에 알려야 할 것을 한 번에 보낸다. 앱을 열 때, 다시 돌아올 때, 권한을 바꾼 뒤 부른다.
///
/// 1. 푸시 토큰 등록(PUT /me/devices)
/// 2. 최근 7일 걸음(PUT /me/steps). 권한이 있으면 백그라운드 주기 작업도 등록한다(StepsBackground).
/// 3. 기기 상태(PUT /me/device-report): 앱 버전, 알림과 걸음 권한. 가족 설정의 "가족 폰 상태"가 이것을 보여 준다.
///    부모님 폰에서 알림이 꺼져 있으면 자녀가 알아채고 켜 드릴 수 있게 하려는 것이다.
///
/// 하나가 실패해도 나머지는 보낸다. 모두 다음에 앱을 열 때 다시 보내므로 실패를 사용자에게 알리지 않는다.
/// 쓰는 곳: app.dart(앱 수명 주기), PermissionScreen.
class DeviceSync {
  DeviceSync(this._ref);

  final Ref _ref;

  /// 앱으로 돌아올 때마다 보내지 않게 하는 간격. 걸음은 몇 분 단위로 볼 일이 없다.
  static const minInterval = Duration(minutes: 15);
  DateTime? _lastRun;

  /// [force]가 false면 [minInterval] 안에 다시 부를 때 건너뛴다.
  Future<void> run({bool force = false}) async {
    final now = DateTime.now();
    final last = _lastRun;
    if (!force && last != null && now.difference(last) < minInterval) {
      return;
    }
    _lastRun = now;

    final api = _ref.read(apiClientProvider);
    final push = _ref.read(pushServiceProvider);
    final steps = _ref.read(stepsSyncProvider);
    final deviceId = await _ref.read(tokenStoreProvider).deviceId();

    await _quietly(() => push.register(deviceId));
    await _quietly(steps.upload);
    // 걸음 권한이 있으면 앱을 안 열어도 올리도록 주기 작업을 걸어 둔다(이미 있으면 그대로).
    await _quietly(() async {
      if (await steps.allowed()) {
        await StepsBackground.schedule();
      }
    });
    await _quietly(() async {
      final info = await PackageInfo.fromPlatform();
      await api.put(
        '/api/v1/me/device-report',
        body: {
          'deviceId': deviceId,
          'platform': 'ANDROID',
          'appVersion': info.version,
          'notificationsAllowed': await push.allowed(),
          'stepsAllowed': await steps.allowed(),
        },
      );
    });
  }

  static Future<void> _quietly(Future<void> Function() body) async {
    try {
      await body();
    } catch (_) {
      // 위 설명대로 다음에 다시 보낸다.
    }
  }
}

final deviceSyncProvider = Provider<DeviceSync>(DeviceSync.new);
