import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import 'api_failure_mapper.dart';
import 'auth_interceptor.dart';
import 'session.dart';
import 'token_store.dart';

/// JSON 객체 한 개. 서버 응답 DTO를 앱 모델로 바꿀 때 쓴다.
typedef Json = Map<String, dynamic>;

/// 서버 주소가 들어 있으면 실제 API를, 비어 있으면 가짜 저장소를 쓴다.
/// 기능별 providers 파일이 이 값으로 Api와 Fake 중 하나를 고른다. 테스트와 디자인 확인은 비워 둔 채로 돈다.
const bool useApi = AppConfig.apiBaseUrl != '';

/// 서버에 보내는 모든 요청의 입구. Spring의 RestClient 하나를 감싼 서비스와 같다.
///
/// 하는 일:
/// - 기본 주소, 시간 제한, JSON 설정을 한 곳에서 정한다.
/// - 토큰 붙이기와 갱신은 [AuthInterceptor]가 한다.
/// - 실패는 모두 [failureFrom]으로 AppFailure로 바꿔 던진다. 그래서 API 리포지토리는 try/catch 없이 써도 화면에 맞는 실패 화면이 뜬다.
///
/// 돌려주는 값은 응답 본문(JSON을 푼 Map이나 List, 204면 null)이다.
class ApiClient {
  ApiClient(this._dio);

  final Dio _dio;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _dio.get<dynamic>(path, queryParameters: query));

  Future<dynamic> post(String path, {Object? body, bool skipAuth = false}) =>
      _send(
        () => _dio.post<dynamic>(
          path,
          data: body,
          options: Options(extra: {AuthInterceptor.skipAuth: skipAuth}),
        ),
      );

  Future<dynamic> put(String path, {Object? body}) =>
      _send(() => _dio.put<dynamic>(path, data: body));

  Future<dynamic> patch(String path, {Object? body}) =>
      _send(() => _dio.patch<dynamic>(path, data: body));

  Future<dynamic> delete(String path, {Object? body}) =>
      _send(() => _dio.delete<dynamic>(path, data: body));

  /// GET 결과를 JSON 객체로. 서버 응답이 객체인 경로에만 쓴다.
  Future<Json> getJson(String path, {Map<String, dynamic>? query}) async =>
      await get(path, query: query) as Json;

  Future<dynamic> _send(Future<Response<dynamic>> Function() call) async {
    try {
      final response = await call();
      return response.data;
    } on DioException catch (error) {
      throw failureFrom(error);
    }
  }
}

/// 공통 dio 설정. 기본 주소와 시간 제한이 같은 dio를 두 개 만든다(인터셉터 있는 것, 없는 것).
Dio _baseDio(String baseUrl, HttpClientAdapter? adapter) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 6),
      receiveTimeout: const Duration(seconds: 20),
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
    ),
  );
  if (adapter != null) {
    dio.httpClientAdapter = adapter;
  }
  return dio;
}

/// [ApiClient]를 조립한다. 앱은 [apiClientProvider]로, 테스트는 가짜 서버([adapter])를 넣어 직접 부른다.
ApiClient buildApiClient({
  required TokenStore store,
  required void Function() onSignedOut,
  String baseUrl = AppConfig.apiBaseUrl,
  HttpClientAdapter? adapter,
  bool clearOnSignOut = true,
}) {
  final dio = _baseDio(baseUrl, adapter);
  dio.interceptors.add(
    AuthInterceptor(
      store: store,
      plainDio: _baseDio(baseUrl, adapter),
      onSignedOut: onSignedOut,
      clearOnSignOut: clearOnSignOut,
    ),
  );
  return ApiClient(dio);
}

/// 토큰 저장소. 테스트에서는 MemoryTokenStore로 바꿔 끼운다.
final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());

/// 앱 전체가 하나를 같이 쓴다. 토큰이 풀리면 [SessionController.markSignedOut]을 불러 라우터가 시작 화면으로 보낸다.
final apiClientProvider = Provider<ApiClient>(
  (ref) => buildApiClient(
    store: ref.watch(tokenStoreProvider),
    onSignedOut: () => ref.read(sessionProvider.notifier).markSignedOut(),
  ),
);
