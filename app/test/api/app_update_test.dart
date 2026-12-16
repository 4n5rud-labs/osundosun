import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osondoson/core/api/api_client.dart';
import 'package:osondoson/core/api/token_store.dart';
import 'package:osondoson/core/device/app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'fake_server.dart';

/// 업데이트 확인: 지금 버전을 보내고, 실패해도 앱을 막지 않는지 본다.
void main() {
  late FakeServer server;
  late ProviderContainer container;

  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: '오손도손',
      packageName: 'com.osondoson.app',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    server = FakeServer();
    container = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(
          buildApiClient(
            store: MemoryTokenStore(),
            onSignedOut: () {},
            baseUrl: 'https://api.test',
            adapter: server,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
  });

  test('지금 버전을 보내고 꼭 필요한 업데이트인지 받는다', () async {
    server.on(
      'GET /api/v1/app/version',
      (_) => const FakeReply.ok({
        'latestVersion': '1.2.0',
        'minVersion': '1.1.0',
        'downloadUrl': 'https://apk.test/osondoson.apk',
        'releaseNotes': '사진 댓글이 생겼어요.',
        'updateAvailable': true,
        'updateRequired': true,
      }),
    );

    await container.read(appUpdateProvider.notifier).check(force: true);

    final release = container.read(appUpdateProvider)!;
    expect(release.updateRequired, isTrue);
    expect(release.latestVersion, '1.2.0');
    expect(server.requests.single.uri.queryParameters['current'], '1.0.0');
  });

  test('확인이 실패하면 아무것도 막지 않는다', () async {
    server.on('GET /api/v1/app/version', (_) => problem(503, 'DOWN'));

    await container.read(appUpdateProvider.notifier).check(force: true);

    expect(container.read(appUpdateProvider), isNull);
  });

  test('30분 안에 다시 부르면 서버에 묻지 않는다', () async {
    server.on(
      'GET /api/v1/app/version',
      (_) => const FakeReply.ok({
        'latestVersion': '1.0.0',
        'updateAvailable': false,
        'updateRequired': false,
      }),
    );
    final update = container.read(appUpdateProvider.notifier);

    await update.check(force: true);
    await update.check();

    expect(server.calls, hasLength(1));
  });
}
