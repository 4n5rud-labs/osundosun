import 'package:flutter_test/flutter_test.dart';
import 'package:osondoson/core/api/api_client.dart';
import 'package:osondoson/core/api/json_read.dart';
import 'package:osondoson/core/api/session.dart';
import 'package:osondoson/core/api/token_store.dart';
import 'package:osondoson/core/data/app_failure.dart';
import 'package:osondoson/core/model/mascot_color.dart';
import 'package:osondoson/core/router/app_router.dart';
import 'package:osondoson/core/router/routes.dart';
import 'package:osondoson/features/bucket/data/bucket_models.dart';

import 'fake_server.dart';

/// 서버 연결의 바탕(토큰 갱신, 실패 변환, 로그인 상태 경로, JSON 변환)을 가짜 서버로 확인한다.
void main() {
  const old = AuthTokens(
    accessToken: 'old-access',
    refreshToken: 'old-refresh',
  );
  const fresh = AuthTokens(
    accessToken: 'new-access',
    refreshToken: 'new-refresh',
  );

  group('AuthInterceptor', () {
    late FakeServer server;
    late MemoryTokenStore store;
    late int signedOut;
    late ApiClient api;

    setUp(() {
      server = FakeServer();
      store = MemoryTokenStore(old);
      signedOut = 0;
      api = buildApiClient(
        store: store,
        onSignedOut: () => signedOut++,
        baseUrl: 'https://api.test',
        adapter: server,
      );
    });

    void expireOldToken(String route, Object okBody) {
      server.on(route, (request) {
        if (request.headers['Authorization'] == 'Bearer new-access') {
          return FakeReply.ok(okBody);
        }
        return problem(401, 'TOKEN_EXPIRED');
      });
    }

    test('액세스 토큰이 만료되면 한 번 갱신하고 다시 보낸다', () async {
      expireOldToken('GET /api/v1/me', {'name': '민준'});
      server.on(
        'POST /api/v1/auth/refresh',
        (_) => const FakeReply.ok({
          'accessToken': 'new-access',
          'refreshToken': 'new-refresh',
        }),
      );

      final body = await api.getJson('/api/v1/me');

      expect(body['name'], '민준');
      expect((await store.read())!.refreshToken, fresh.refreshToken);
      expect(server.calls, [
        'GET /api/v1/me',
        'POST /api/v1/auth/refresh',
        'GET /api/v1/me',
      ]);
      expect(signedOut, 0);
    });

    test('동시에 만료된 요청 여럿도 갱신은 한 번만 한다(리프레시 토큰 회전)', () async {
      expireOldToken('GET /api/v1/me', {'name': '민준'});
      expireOldToken('GET /api/v1/families', {'families': []});
      server.on(
        'POST /api/v1/auth/refresh',
        (_) => const FakeReply.ok({
          'accessToken': 'new-access',
          'refreshToken': 'new-refresh',
        }),
      );

      await Future.wait([
        api.getJson('/api/v1/me'),
        api.getJson('/api/v1/families'),
      ]);

      expect(
        server.calls.where((call) => call == 'POST /api/v1/auth/refresh'),
        hasLength(1),
      );
    });

    test('리프레시 토큰도 무효면 토큰을 지우고 로그아웃으로 알린다', () async {
      server.on('GET /api/v1/me', (_) => problem(401, 'TOKEN_EXPIRED'));
      server.on(
        'POST /api/v1/auth/refresh',
        (_) => problem(401, 'REFRESH_TOKEN_INVALID'),
      );

      await expectLater(
        api.getJson('/api/v1/me'),
        throwsA(isA<SignedOutFailure>()),
      );
      expect(await store.read(), isNull);
      expect(signedOut, 1);
    });

    test('위조된 토큰(TOKEN_INVALID)은 갱신하지 않고 바로 로그아웃한다', () async {
      server.on('GET /api/v1/me', (_) => problem(401, 'TOKEN_INVALID'));

      await expectLater(
        api.getJson('/api/v1/me'),
        throwsA(isA<SignedOutFailure>()),
      );
      expect(server.calls, ['GET /api/v1/me']);
      expect(signedOut, 1);
    });

    test('갱신 중 인터넷이 끊기면 로그인은 그대로 둔다', () async {
      server.on('GET /api/v1/me', (_) => problem(401, 'TOKEN_EXPIRED'));
      server.on('POST /api/v1/auth/refresh', (_) => problem(503, 'DOWN'));

      await expectLater(
        api.getJson('/api/v1/me'),
        throwsA(isA<ServerFailure>()),
      );
      expect(await store.read(), isNotNull);
      expect(signedOut, 0);
    });

    test('저장소의 토큰이 바뀌어 있으면(백그라운드 작업이 갱신) 갱신 없이 그 토큰으로 다시 보낸다', () async {
      final stale = _StaleStore(memory: old, disk: fresh);
      final client = buildApiClient(
        store: stale,
        onSignedOut: () => signedOut++,
        baseUrl: 'https://api.test',
        adapter: server,
      );
      expireOldToken('GET /api/v1/me', {'name': '민준'});

      final body = await client.getJson('/api/v1/me');

      expect(body['name'], '민준');
      expect(server.calls, ['GET /api/v1/me', 'GET /api/v1/me']);
      expect(signedOut, 0);
    });

    test('백그라운드용(clearOnSignOut false)은 로그인이 풀려도 토큰을 지우지 않는다', () async {
      final client = buildApiClient(
        store: store,
        onSignedOut: () => signedOut++,
        baseUrl: 'https://api.test',
        adapter: server,
        clearOnSignOut: false,
      );
      server.on('GET /api/v1/me', (_) => problem(401, 'TOKEN_INVALID'));

      await expectLater(
        client.getJson('/api/v1/me'),
        throwsA(isA<SignedOutFailure>()),
      );
      expect(await store.read(), isNotNull);
    });

    test('로그인 요청에는 토큰을 붙이지 않는다', () async {
      server.on(
        'POST /api/v1/auth/login/kakao',
        (_) => const FakeReply.ok({'accessToken': 'a', 'refreshToken': 'r'}),
      );

      await api.post('/api/v1/auth/login/kakao', skipAuth: true, body: {});

      expect(server.requests.single.headers['Authorization'], isNull);
    });
  });

  group('실패 변환', () {
    late FakeServer server;
    late ApiClient api;

    setUp(() {
      server = FakeServer();
      api = buildApiClient(
        store: MemoryTokenStore(old),
        onSignedOut: () {},
        baseUrl: 'https://api.test',
        adapter: server,
      );
    });

    var next = 0;

    /// 부를 때마다 다른 경로를 쓴다. 같은 경로에 응답을 여러 번 걸면 차례로 쓰이기 때문이다.
    Future<Object?> failureOf(FakeReply reply) async {
      final path = '/x${next++}';
      server.on('GET $path', (_) => reply);
      try {
        await api.get(path);
      } catch (error) {
        return error;
      }
      return null;
    }

    test('초대 코드는 이름으로 나눈다', () async {
      expect(
        await failureOf(problem(410, 'INVITE_EXPIRED')),
        isA<InviteExpiredFailure>(),
      );
      expect(
        await failureOf(problem(404, 'INVITE_LINK_INVALID')),
        isA<InviteInvalidFailure>(),
      );
    });

    test('404는 무엇이 없어졌는지 고른다', () async {
      final photo = await failureOf(problem(404, 'PHOTO_NOT_FOUND'));
      expect((photo as GoneFailure).what, GoneWhat.photo);
      final other = await failureOf(problem(404, 'FAMILY_NOT_FOUND'));
      expect((other as GoneFailure).what, GoneWhat.content);
    });

    test('입력 오류는 필드 메시지를 먼저 보여 준다', () async {
      final failure = await failureOf(
        const FakeReply(400, {
          'status': 400,
          'code': 'INVALID_INPUT',
          'detail': '입력값을 확인해 주세요.',
          'errors': [
            {'field': 'name', 'message': '가족 이름을 입력해 주세요.'},
          ],
        }),
      );
      expect((failure as ValidationFailure).message, '가족 이름을 입력해 주세요.');
    });

    test('403과 409는 서버 문장을 그대로 쓴다', () async {
      final failure = await failureOf(
        problem(403, 'NOT_FAMILY_OWNER', '가족을 만든 사람만 할 수 있습니다.'),
      );
      expect((failure as ValidationFailure).message, '가족을 만든 사람만 할 수 있습니다.');
    });

    test('5xx는 서버 문제다', () async {
      expect(
        await failureOf(problem(500, 'INTERNAL_ERROR')),
        isA<ServerFailure>(),
      );
    });
  });

  group('로그인 상태에 따른 경로', () {
    String? go(Session session, String location) =>
        sessionRedirect(session, Uri.parse(location));

    const signedOut = Session.signedOut;
    const noFamily = Session(signedIn: true);
    const ready = Session(signedIn: true, familyId: 'f1');

    test('로그인 전에는 시작 화면과 약관만 열린다', () {
      expect(go(signedOut, Routes.start), isNull);
      expect(go(signedOut, '/legal/terms'), isNull);
      expect(go(signedOut, Routes.home), Routes.start);
    });

    test('초대 링크로 열면 로그인 뒤 그 링크로 돌아간다', () {
      const link = '/i/k3Vq9xTz0bLm2RfWc7YhNa';
      final start = go(signedOut, link)!;
      expect(start, startsWith(Routes.start));
      expect(Uri.parse(start).queryParameters['next'], link);

      expect(go(noFamily, start), link);
      expect(go(ready, start), link);
    });

    test('next에 초대가 아닌 경로가 오면 무시한다', () {
      expect(go(ready, '/start?next=/settings/delete-account'), Routes.home);
    });

    test('가족이 없으면 가족 고르기로 보낸다', () {
      expect(go(noFamily, Routes.home), Routes.familyChoice);
      expect(go(noFamily, Routes.start), Routes.familyChoice);
      expect(go(noFamily, Routes.familyChoice), isNull);
      expect(go(noFamily, Routes.createFamily), isNull);
      expect(go(noFamily, Routes.joinLink), isNull);
    });

    test('가족이 있으면 시작 화면에서 홈으로 보낸다', () {
      expect(go(ready, Routes.start), Routes.home);
      expect(go(ready, Routes.album), isNull);
    });
  });

  group('JSON 변환', () {
    test('서버 enum 이름과 앱 enum을 오간다', () {
      expect(JsonWrite.enumName(BucketWhen.thisYear), 'THIS_YEAR');
      expect(
        JsonRead.enumOf(BucketWhen.values, 'NEXT_SPRING'),
        BucketWhen.nextSpring,
      );
      expect(JsonRead.color('LAVENDER'), MascotColor.lavender);
      // 모르는 값이면 앱이 죽지 않고 첫 값으로 그린다.
      expect(
        JsonRead.enumOf(BucketWhen.values, 'NEW_VALUE'),
        BucketWhen.thisYear,
      );
    });

    test('일정 시각은 폰 시간대를 붙여 보낸다', () {
      final local = DateTime(2026, 11, 4, 9, 5);
      final text = JsonWrite.offsetDateTime(local);
      expect(text, startsWith('2026-11-04T09:05:00'));
      expect(DateTime.parse(text).toLocal(), local);
    });
  });
}

/// 메모리에는 옛 토큰, 폰 저장소에는 새 토큰이 있는 상황(다른 엔진이 갱신해 저장한 뒤).
class _StaleStore implements TokenStore {
  _StaleStore({required this.memory, required this.disk});

  AuthTokens? memory;
  final AuthTokens disk;

  @override
  Future<AuthTokens?> read() async => memory;

  @override
  Future<AuthTokens?> reload() async => memory = disk;

  @override
  Future<void> save(AuthTokens tokens) async => memory = tokens;

  @override
  Future<void> clear() async => memory = null;

  @override
  Future<String> deviceId() async => 'device';
}
