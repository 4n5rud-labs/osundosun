import 'package:dio/dio.dart';

import '../data/app_failure.dart';

/// dio가 던진 예외를 화면이 아는 [AppFailure]로 바꾸는 단 한 곳.
///
/// 서버는 실패를 ProblemDetail(RFC 9457)로 돌려주고 우리 서버는 여기에 code(ErrorCode 이름)를 붙인다.
/// 예: {"status":410,"detail":"초대 링크가 만료됐어요.","code":"INVITE_EXPIRED"}
/// 화면별로 따로 나눠야 하는 코드만 이름으로 고르고, 나머지는 상태 코드로 묶는다.
/// Spring으로 치면 @RestControllerAdvice의 반대편, 클라이언트 쪽 에러 변환기다.
///
/// 쓰는 곳: ApiClient의 모든 요청.
AppFailure failureFrom(DioException error) {
  final inner = error.error;
  if (inner is AppFailure) {
    // AuthInterceptor가 로그아웃 처리 뒤 SignedOutFailure를 실어 보낸 경우.
    return inner;
  }
  if (error.type != DioExceptionType.badResponse) {
    // 연결 실패, 시간 초과, 취소. 응답 자체가 없으니 인터넷 문제로 본다.
    return const NetworkFailure();
  }

  final status = error.response?.statusCode ?? 0;
  final body = error.response?.data;
  final problem = body is Map ? body : const {};
  final code = problem['code'] as String?;

  switch (code) {
    case 'INVITE_EXPIRED':
      return const InviteExpiredFailure();
    case 'INVITE_LINK_INVALID':
      return const InviteInvalidFailure();
    case 'PHOTO_NOT_FOUND':
    case 'MEDIA_NOT_FOUND':
      return const GoneFailure(what: GoneWhat.photo);
    case 'MEMO_NOT_FOUND':
      return const GoneFailure(what: GoneWhat.memo);
    case 'EVENT_NOT_FOUND':
      return const GoneFailure(what: GoneWhat.event);
    case 'POLL_NOT_FOUND':
      return const GoneFailure(what: GoneWhat.poll);
  }

  if (status == 401) {
    return const SignedOutFailure();
  }
  if (status == 404) {
    return const GoneFailure();
  }
  if (status >= 500) {
    return const ServerFailure();
  }
  return ValidationFailure(_messageOf(problem));
}

/// 사용자에게 보일 한 줄. 입력 검증 실패(INVALID_INPUT)는 errors[0].message가 더 구체적이라 그것을 먼저 쓴다.
/// 서버 메시지는 이미 한국어 문장이라 그대로 보여 준다.
String _messageOf(Map<dynamic, dynamic> problem) {
  final errors = problem['errors'];
  if (errors is List && errors.isNotEmpty) {
    final first = errors.first;
    if (first is Map && first['message'] is String) {
      return first['message'] as String;
    }
  }
  final detail = problem['detail'];
  if (detail is String && detail.isNotEmpty) {
    return detail;
  }
  return '요청을 처리하지 못했어요';
}
