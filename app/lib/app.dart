import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/api/api_client.dart';
import 'core/api/session.dart';
import 'core/device/app_update.dart';
import 'core/device/device_sync.dart';
import 'core/device/push_service.dart';
import 'core/device/steps_background.dart';
import 'core/preferences/text_size.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_banner.dart';
import 'core/widgets/feedback.dart';
import 'features/album/album_providers.dart';

/// 앱의 뿌리 위젯. main.dart가 ProviderScope로 감싸 띄운다.
/// 라우터(appRouterProvider), 테마, 한국어 로케일, 글씨 크기(TextSizeScope)를 여기서 한 번만 정한다. Spring으로 치면 애플리케이션 컨텍스트 설정이다.
///
/// 서버에 붙었을 때(useApi)는 앱 수명 주기도 여기서 본다.
/// - 로그인돼 있으면 앱을 열 때와 다시 돌아올 때 [DeviceSync]로 푸시 토큰, 걸음, 기기 상태를 보낸다.
/// - 알림을 눌러 열리면 그 알림의 가족으로 바꾸고 화면을 연다.
/// - 켤 때와 돌아올 때 새 버전이 있는지 묻는다([AppUpdateController]). 꼭 필요하면 라우터가 업데이트 화면으로 막는다.
class OsondosonApp extends ConsumerStatefulWidget {
  const OsondosonApp({super.key});

  @override
  ConsumerState<OsondosonApp> createState() => _OsondosonAppState();
}

class _OsondosonAppState extends ConsumerState<OsondosonApp>
    with WidgetsBindingObserver {
  StreamSubscription<PushTap>? _taps;

  @override
  void initState() {
    super.initState();
    if (!useApi) {
      return;
    }
    WidgetsBinding.instance.addObserver(this);
    _markForeground(true);
    unawaited(ref.read(appUpdateProvider.notifier).check(force: true));
    _syncIfSignedIn();
    _taps = ref.read(pushServiceProvider).taps().listen(_openTap);
  }

  /// 앱이 앞에 떠 있는 동안 5분마다 "앞에 있음" 표시를 새로 쓴다.
  /// 표시는 30분 뒤 만료된다(앱이 비정상 종료돼도 백그라운드 걸음이 영영 멈추지 않게). 돌아올 때만 쓰면
  /// 앱을 30분 넘게 켜 둔 동안 표시가 만료돼 백그라운드 작업이 같이 돌고, 둘이 토큰을 동시에 갱신할 수 있었다.
  Timer? _foregroundBeat;

  void _markForeground(bool foreground) {
    _foregroundBeat?.cancel();
    _foregroundBeat = null;
    unawaited(StepsBackground.markForeground(foreground));
    if (foreground) {
      _foregroundBeat = Timer.periodic(
        const Duration(minutes: 5),
        (_) => unawaited(StepsBackground.markForeground(true)),
      );
    }
  }

  @override
  void dispose() {
    _foregroundBeat?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _taps?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 화면에 떠 있는 동안은 걸음 백그라운드 작업이 쉬게 한다(토큰 갱신이 겹치지 않게, StepsBackground 설명).
    if (state == AppLifecycleState.resumed) {
      _markForeground(true);
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _markForeground(false);
    }
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    }
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(appUpdateProvider.notifier).check());
      _syncIfSignedIn();
      _refreshPhotoUrlsIfStale();
    }
  }

  /// 뒤로 간 때. 오래 있다 돌아오면 사진 주소를 새로 받는다([_refreshPhotoUrlsIfStale]).
  DateTime? _pausedAt;

  /// 사진 주소(presigned)는 1시간 뒤 만료된다. 50분 넘게 뒤에 있다 돌아오면, 화면에 남은 앨범 목록의 주소가 곧 깨지므로
  /// 앨범을 다시 읽어 새 주소를 받는다. 이미 받은 사진은 디스크 캐시(사진 id가 키)에서 그대로 나오므로 다시 받지 않는다.
  void _refreshPhotoUrlsIfStale() {
    final pausedAt = _pausedAt;
    _pausedAt = null;
    if (pausedAt == null || !ref.read(sessionProvider).signedIn) {
      return;
    }
    if (DateTime.now().difference(pausedAt) > const Duration(minutes: 50)) {
      invalidateAlbum(ref);
    }
  }

  void _syncIfSignedIn() {
    if (ref.read(sessionProvider).signedIn) {
      unawaited(ref.read(deviceSyncProvider).run());
    }
  }

  /// 로그인 전이면 열지 않는다(라우터가 시작 화면으로 돌려보낸다). 다른 가족 알림이면 그 가족으로 바꾼 뒤 연다.
  Future<void> _openTap(PushTap tap) async {
    final session = ref.read(sessionProvider);
    if (!session.signedIn) {
      return;
    }
    final familyId = tap.familyId;
    if (familyId != null && familyId != session.familyId) {
      await ref.read(sessionProvider.notifier).selectFamily(familyId);
    }
    ref.read(appRouterProvider).push(tap.route);
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    if (useApi) {
      // 방금 로그인했으면 기다리지 않고 바로 보낸다.
      ref.listen(sessionProvider.select((session) => session.signedIn), (
        before,
        signedIn,
      ) {
        if (signedIn && before == false) {
          unawaited(ref.read(deviceSyncProvider).run(force: true));
        }
      });
    }

    return MaterialApp.router(
      title: '오손도손',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: router,
      scaffoldMessengerKey: appMessengerKey,
      locale: const Locale('ko', 'KR'),
      supportedLocales: const [Locale('ko', 'KR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // 배너(성공, 안내, 에러)는 모든 화면 위에 겹쳐 뜬다. 화면 배치를 밀지 않게 여기 한 곳에 둔다.
      builder: (context, child) =>
          TextSizeScope(child: BannerHost(child: child!)),
    );
  }
}
