import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/health.dart';

import '../api/api_client.dart';
import '../api/json_read.dart';
import '../util/date_format.dart';

/// 함께 걷기: 폰의 Health Connect에서 하루 걸음 합계를 읽어 서버(PUT /me/steps)로 올린다.
///
/// 왜 7일치를 한꺼번에 올리나: 앱을 며칠 안 열면 그 사이 걸음이 빠진다. 서버는 오늘부터 7일 전까지 받고(STEP_DAY_INVALID 규칙),
/// 같은 날은 덮어쓰므로 여러 번 올려도 괜찮다.
/// 걸음은 숫자만 올린다. 경로나 시간대별 기록은 읽지 않는다(권한도 READ_STEPS 하나뿐이다).
///
/// Health Connect가 없는 폰(Android 13 이하에서 앱을 안 깐 경우)은 [available]이 false이고 함께 걷기는 가족 합계만 본다.
/// 쓰는 곳: DeviceSync(앱을 열 때와 돌아올 때), StepsBackground(앱을 안 열어도 한 시간쯤마다), PermissionScreen(권한).
class StepsSync {
  StepsSync(this._api);

  final ApiClient _api;
  final _health = Health();
  bool _configured = false;

  static const _types = [HealthDataType.STEPS];

  Future<void> _configure() async {
    if (!_configured) {
      await _health.configure();
      _configured = true;
    }
  }

  Future<bool> available() async {
    try {
      await _configure();
      final status = await _health.getHealthConnectSdkStatus();
      return status == HealthConnectSdkStatus.sdkAvailable;
    } catch (_) {
      return false;
    }
  }

  /// 권한 창을 띄운다. Health Connect가 없으면 false.
  Future<bool> requestPermission() async {
    if (!await available()) {
      return false;
    }
    try {
      final granted = await _health.requestAuthorization(
        _types,
        permissions: const [HealthDataAccess.READ],
      );
      if (granted) {
        await _requestBackground();
      }
      return granted;
    } catch (_) {
      return false;
    }
  }

  /// Android 14부터는 앱이 꺼져 있을 때 읽으려면 백그라운드 읽기 권한을 따로 받아야 한다(StepsBackground).
  /// 거절해도 걸음은 앱을 열 때 올라가므로 결과는 보지 않는다. 13 이하나 지원 안 하는 폰은 건너뛴다.
  Future<void> _requestBackground() async {
    try {
      if (!await _health.isHealthDataInBackgroundAvailable()) {
        return;
      }
      if (await _health.isHealthDataInBackgroundAuthorized()) {
        return;
      }
      await _health.requestHealthDataInBackgroundAuthorization();
    } catch (_) {
      // 위 설명대로 넘어간다.
    }
  }

  /// 창 없이 지금 권한. 기기 상태 보고(stepsAllowed)에 쓴다.
  Future<bool> allowed() async {
    if (!await available()) {
      return false;
    }
    try {
      return await _health.hasPermissions(
            _types,
            permissions: const [HealthDataAccess.READ],
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// 오늘을 포함한 최근 7일의 하루 합계를 올린다. 권한이 없으면 아무것도 하지 않는다.
  /// 날 경계는 폰 시간대 자정이다. 가족 시간대와 다르면(해외에 사는 가족) 그 사람의 하루로 센다.
  Future<void> upload({DateTime? now}) async {
    if (!await allowed()) {
      return;
    }
    final today = KDate.dateOnly(now ?? DateTime.now());
    final days = <Json>[];
    for (var back = 6; back >= 0; back--) {
      final start = today.subtract(Duration(days: back));
      final end = back == 0
          ? (now ?? DateTime.now())
          : start.add(const Duration(days: 1));
      final steps = await _health.getTotalStepsInInterval(start, end) ?? 0;
      days.add({'day': JsonWrite.date(start), 'steps': steps});
    }
    await _api.put('/api/v1/me/steps', body: {'days': days});
  }
}

final stepsSyncProvider = Provider<StepsSync>(
  (ref) => StepsSync(ref.watch(apiClientProvider)),
);
