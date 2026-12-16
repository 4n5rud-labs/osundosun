import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';

import 'app.dart';
import 'core/api/api_client.dart';
import 'core/api/session.dart';
import 'core/api/token_store.dart';
import 'core/config/app_config.dart';
import 'core/data/app_failure.dart';
import 'core/device/push_service.dart';
import 'core/widgets/feedback.dart';

/// Riverpod 3의 자동 다시 부르기를 끈다.
///
/// 기본값은 실패한 provider를 0.2초부터 6.4초까지 늘려 가며 10번 다시 부른다. 그동안 화면은 "불러오는 중"으로 남아
/// 서버에 닿지 못할 때 30초 넘게 멈춘 것처럼 보였다(2026-11-05 홈, 캘린더). 가족 앱은 실패 화면의 "다시 시도" 버튼과
/// 앱으로 돌아올 때 새로 불러오기로 충분해서, 자동으로 다시 부르지 않고 바로 실패 화면을 보인다.
Duration? noAutoRetry(int retryCount, Object error) => null;

/// 앱 시작. 서버 주소가 있으면(useApi) SDK를 초기화하고 폰에 남은 로그인 상태를 읽은 뒤 화면을 띄운다.
/// 서버 주소가 없으면 예전처럼 가짜 저장소로 바로 뜬다.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 버튼 동작(저장, 지우기 등)이 서버 실패를 잡지 않으면 여기로 온다. 토스트 한 줄로 알리고 앱은 계속 돈다.
  // 화면마다 try/catch를 두지 않아도 사용자가 "눌렀는데 아무 일도 없다"를 겪지 않게 하는 안전망이다.
  // Spring의 @ControllerAdvice처럼 마지막에 한 번 받는 자리다. AppFailure가 아니면(진짜 버그) 기본 처리로 넘긴다.
  PlatformDispatcher.instance.onError = (error, stack) {
    if (error is AppFailure) {
      showErrorBanner(error.notice);
      return true;
    }
    return false;
  };

  if (!useApi) {
    runApp(const ProviderScope(retry: noAutoRetry, child: OsondosonApp()));
    return;
  }

  if (AppConfig.kakaoNativeAppKey.isNotEmpty) {
    KakaoSdk.init(nativeAppKey: AppConfig.kakaoNativeAppKey);
  }
  final firebaseReady = await PushService.initializeFirebase();
  // 저장소 객체를 여기서 만들어 provider에 넘긴다. 같은 객체여야 메모리에 올려 둔 토큰을 다시 읽지 않는다.
  final store = SecureTokenStore();
  final session = await SessionController.restore(store);

  runApp(
    ProviderScope(
      retry: noAutoRetry,
      overrides: [
        tokenStoreProvider.overrideWithValue(store),
        initialSessionProvider.overrideWithValue(session),
        firebaseReadyProvider.overrideWithValue(firebaseReady),
      ],
      child: const OsondosonApp(),
    ),
  );
}
