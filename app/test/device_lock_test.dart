import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:osondoson/core/device/device_lock.dart';

/// 잠긴 메모 열기: 폰 잠금 결과를 화면이 쓸 세 가지로 나누는지 본다.
void main() {
  test('확인하면 열고, 창을 닫으면 잠긴 채로 둔다', () async {
    expect(await DeviceLock(_Auth(passes: true)).unlock(), UnlockResult.passed);
    expect(
      await DeviceLock(_Auth(passes: false)).unlock(),
      UnlockResult.failed,
    );
  });

  test('화면 잠금이 없는 폰은 확인 없이 연다', () async {
    expect(
      await DeviceLock(_Auth(supported: false)).unlock(),
      UnlockResult.noLock,
    );
    expect(
      await DeviceLock(_Auth(throws: LocalAuthExceptionCode.noCredentialsSet))
          .unlock(),
      UnlockResult.noLock,
    );
  });

  test('사용자가 취소하면 실패로 본다', () async {
    expect(
      await DeviceLock(_Auth(throws: LocalAuthExceptionCode.userCanceled))
          .unlock(),
      UnlockResult.failed,
    );
  });
}

class _Auth implements LocalAuthentication {
  _Auth({this.supported = true, this.passes = true, this.throws});

  final bool supported;
  final bool passes;
  final LocalAuthExceptionCode? throws;

  @override
  Future<bool> isDeviceSupported() async => supported;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<Object> authMessages = const [],
    bool biometricOnly = false,
    bool sensitiveTransaction = true,
    bool persistAcrossBackgrounding = false,
  }) async {
    final code = throws;
    if (code != null) {
      throw LocalAuthException(code: code);
    }
    return passes;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
