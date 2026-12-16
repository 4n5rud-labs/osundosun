import 'package:dio/dio.dart';

import '../data/app_failure.dart';
import 'token_store.dart';

/// 요청마다 액세스 토큰을 붙이고, 만료(401 TOKEN_EXPIRED)면 한 번 갱신한 뒤 다시 보낸다.
/// Spring으로 치면 RestTemplate의 ClientHttpRequestInterceptor다.
///
/// 서버 규칙(ProblemDetailAuthenticationEntryPoint):
/// - TOKEN_EXPIRED: 액세스 토큰(15분)만 지났다. POST /auth/refresh로 새 쌍을 받는다.
/// - TOKEN_INVALID, AUTH_REQUIRED: 고칠 수 없다. 로그아웃한다.
/// - 리프레시가 REFRESH_TOKEN_INVALID(90일 지남, 이미 쓴 토큰, 탈퇴)면 로그아웃한다.
///
/// QueuedInterceptor를 쓰는 이유: 홈 화면은 요청 여러 개를 한꺼번에 보낸다. 토큰이 막 만료됐으면 모두 401을 받는데,
/// 각자 리프레시하면 서버의 리프레시 토큰 회전 때문에 두 번째 요청이 "이미 쓴 토큰"으로 걸려 로그아웃된다.
/// 큐로 줄을 세우면 첫 요청만 갱신하고, 뒤 요청은 바뀐 토큰을 보고 갱신 없이 다시 보낸다.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required this._store,
    required this._plainDio,
    required this._onSignedOut,
    this._clearOnSignOut = true,
  });

  final TokenStore _store;

  /// 인터셉터가 없는 dio. 갱신 요청과 다시 보내기에 쓴다. 같은 dio로 보내면 이 인터셉터 큐에 다시 걸려 멈춘다.
  final Dio _plainDio;
  final void Function() _onSignedOut;

  /// 로그인이 풀렸을 때 저장된 토큰을 지울지. 걸음 백그라운드 작업은 false로 만든다(StepsBackground 설명 3번).
  final bool _clearOnSignOut;

  /// 요청 extra에 이 키가 true면 토큰을 붙이지 않는다(로그인, 갱신 요청).
  static const skipAuth = 'skipAuth';
  static const _retried = 'authRetried';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[skipAuth] != true) {
      final tokens = await _store.read();
      if (tokens != null) {
        options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final error = err;
    final options = error.requestOptions;
    if (error.response?.statusCode != 401 || options.extra[skipAuth] == true) {
      return handler.next(error);
    }
    if (_codeOf(error) != 'TOKEN_EXPIRED' || options.extra[_retried] == true) {
      return _signOut(error, handler);
    }

    // 메모리 값이 아니라 저장소에서 다시 읽는다. 백그라운드 작업이 그새 갱신해 두었을 수 있다.
    final tokens = await _store.reload();
    if (tokens == null) {
      return _signOut(error, handler);
    }

    // 앞 요청(또는 백그라운드 작업)이 이미 갱신했으면 보낸 토큰과 저장된 토큰이 다르다. 그때는 갱신 없이 새 토큰으로 다시 보낸다.
    final sent = options.headers['Authorization'];
    var current = tokens;
    if (sent == 'Bearer ${tokens.accessToken}') {
      final AuthTokens? refreshed;
      try {
        refreshed = await _refresh(tokens.refreshToken);
      } on DioException catch (refreshError) {
        // 인터넷 문제. 로그인은 그대로 두고 이 요청만 실패시킨다.
        return handler.next(refreshError);
      }
      if (refreshed == null) {
        return _signOut(error, handler);
      }
      current = refreshed;
    }

    try {
      options.headers['Authorization'] = 'Bearer ${current.accessToken}';
      options.extra[_retried] = true;
      handler.resolve(await _plainDio.fetch<dynamic>(options));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  /// 새 토큰 쌍을 받아 저장한다. 리프레시 토큰이 무효(401)면 null, 인터넷 문제면 예외를 그대로 던져 로그아웃하지 않는다.
  /// 인터넷이 잠깐 끊긴 것만으로 로그아웃되면 부모님이 다시 로그인해야 해서다.
  Future<AuthTokens?> _refresh(String refreshToken) async {
    try {
      final response = await _plainDio.post<Map<String, dynamic>>(
        '/api/v1/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      final body = response.data!;
      final tokens = AuthTokens(
        accessToken: body['accessToken'] as String,
        refreshToken: body['refreshToken'] as String,
      );
      await _store.save(tokens);
      return tokens;
    } on DioException catch (refreshError) {
      if (refreshError.response?.statusCode == 401) {
        return null;
      }
      rethrow;
    }
  }

  Future<void> _signOut(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    if (_clearOnSignOut) {
      await _store.clear();
    }
    _onSignedOut();
    handler.next(error.copyWith(error: const SignedOutFailure()));
  }

  static String? _codeOf(DioException error) {
    final data = error.response?.data;
    return data is Map ? data['code'] as String? : null;
  }
}
