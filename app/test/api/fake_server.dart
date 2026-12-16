import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// 테스트용 가짜 서버. dio의 HttpClientAdapter를 바꿔 끼워 "GET /api/v1/..." 별로 정한 응답을 돌려준다.
/// 실제 서버 응답 JSON 모양(서버 DTO)을 그대로 적어 앱의 변환 코드를 확인한다. Spring의 MockRestServiceServer와 같은 역할이다.
class FakeServer implements HttpClientAdapter {
  final Map<String, List<FakeReply Function(RequestOptions)>> _routes = {};

  /// 받은 요청을 순서대로 남긴다. "METHOD path".
  final List<String> calls = [];
  final List<RequestOptions> requests = [];

  /// 같은 경로에 여러 번 등록하면 차례로 쓰고, 마지막 것은 계속 쓴다.
  void on(String route, FakeReply Function(RequestOptions request) reply) {
    _routes.putIfAbsent(route, () => []).add(reply);
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final route = '${options.method} ${options.uri.path}';
    calls.add(route);
    requests.add(options);
    final replies = _routes[route];
    if (replies == null || replies.isEmpty) {
      return _json(404, {'status': 404, 'code': 'NOT_FOUND', 'detail': route});
    }
    final reply = (replies.length > 1 ? replies.removeAt(0) : replies.first)(
      options,
    );
    return _json(reply.status, reply.body);
  }

  ResponseBody _json(int status, Object? body) {
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class FakeReply {
  const FakeReply(this.status, [this.body]);

  const FakeReply.ok(this.body) : status = 200;

  final int status;
  final Object? body;
}

/// ProblemDetail 모양 실패 응답.
FakeReply problem(int status, String code, [String detail = '']) =>
    FakeReply(status, {'status': status, 'code': code, 'detail': detail});
