import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

/// 폰 잠금 확인의 결과.
enum UnlockResult {
  /// 지문, 얼굴, 화면 잠금(PIN, 패턴) 중 하나로 확인했다.
  passed,

  /// 사용자가 창을 닫았거나 확인에 실패했다. 메모는 계속 잠겨 있다.
  failed,

  /// 폰에 화면 잠금이 아예 없다. 확인할 방법이 없으므로 그냥 연다.
  noLock,
}

/// 잠긴 메모를 열 때 폰 주인인지 확인한다(local_auth). 쓰는 곳: 메모 보기 화면(MemoViewScreen).
///
/// 지문만 받지 않고 화면 잠금도 받는다(biometricOnly: false). 부모님 폰은 지문을 등록하지 않은 경우가 많아서다.
///
/// 화면 잠금이 없는 폰에서 열어 주는 이유: 잠금이 없으면 누구나 폰을 열 수 있으니 여기서 막아도 지켜지는 것이 없고,
/// 막으면 그 폰에서는 메모를 영영 못 본다. 대신 화면이 "화면 잠금을 켜 두세요"를 알린다.
///
/// 잠금은 이 폰에서 남이 보는 것만 막는다. 서버는 볼 수 있는 사람(audience)으로 따로 걸러 보내고, 저장할 때는 암호화한다.
class DeviceLock {
  DeviceLock([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  Future<UnlockResult> unlock() async {
    try {
      if (!await _auth.isDeviceSupported()) {
        return UnlockResult.noLock;
      }
      final passed = await _auth.authenticate(
        localizedReason: '잠긴 메모를 열려면 본인인지 확인해 주세요',
        persistAcrossBackgrounding: true,
      );
      return passed ? UnlockResult.passed : UnlockResult.failed;
    } on LocalAuthException catch (error) {
      if (error.code == LocalAuthExceptionCode.noCredentialsSet) {
        return UnlockResult.noLock;
      }
      debugPrint('잠금 확인 실패: ${error.code}');
      return UnlockResult.failed;
    }
  }
}

final deviceLockProvider = Provider<DeviceLock>((ref) => DeviceLock());
