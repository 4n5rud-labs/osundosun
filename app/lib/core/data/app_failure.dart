/// 리포지토리가 던지는 실패. 화면은 FailureView가 종류마다 정해진 실패 화면(인터넷 끊김, 서버 문제, 지워진 내용, 만료된 초대, 업데이트 필요)을 그린다.
/// sealed라 switch에서 빠진 종류가 있으면 컴파일 오류가 난다. API를 붙이면 서버 ProblemDetail의 code를 여기 종류로 바꾸는 곳 한 군데만 만들면 된다.
sealed class AppFailure implements Exception {
  const AppFailure();
}

/// 인터넷이 끊겼거나 서버에 닿지 않았다.
final class NetworkFailure extends AppFailure {
  const NetworkFailure();
}

/// 서버가 5xx를 돌려줬다.
final class ServerFailure extends AppFailure {
  const ServerFailure();
}

/// 지워졌거나 볼 수 없는 내용(404). [what]으로 실패 화면 문구를 고른다.
final class GoneFailure extends AppFailure {
  const GoneFailure({this.what = GoneWhat.content});

  final GoneWhat what;
}

/// GoneFailure가 무엇이 없어졌는지.
enum GoneWhat { content, photo, memo, event, poll }

/// 초대 링크가 24시간을 넘겼다(410 INVITE_EXPIRED).
final class InviteExpiredFailure extends AppFailure {
  const InviteExpiredFailure();
}

/// 초대 링크가 없거나 새 링크를 받아 무효가 됐다(404 INVITE_LINK_INVALID).
/// 만료와 나눈 이유: 링크가 잘려 붙여넣어졌을 때 "다시 붙여넣기"로 고칠 수 있는 경우가 많아서다.
final class InviteInvalidFailure extends AppFailure {
  const InviteInvalidFailure();
}

/// 앱이 너무 오래돼 업데이트해야 한다(GET /app/version의 updateRequired).
final class UpdateRequiredFailure extends AppFailure {
  const UpdateRequiredFailure();
}

/// 서버가 입력을 거절했다(400). [message]를 실패 화면에 그대로 보여 준다.
final class ValidationFailure extends AppFailure {
  const ValidationFailure(this.message);

  final String message;
}

/// 로그인이 풀렸다(401). 리프레시 토큰까지 만료됐거나, 다른 폰에서 탈퇴했거나, 토큰이 위조됐다.
/// AuthInterceptor가 토큰을 지우고 로그인 상태를 바꾸므로 라우터가 시작 화면으로 보낸다. 실패 화면은 그 사이 잠깐 보인다.
final class SignedOutFailure extends AppFailure {
  const SignedOutFailure();
}

/// 토스트 한 줄로 알릴 때의 문구. 실패 화면 전체를 그릴 자리가 없는 버튼 동작(저장, 지우기)에 쓴다.
/// 쓰는 곳: start_screen의 로그인 실패, main의 전역 오류 처리.
extension AppFailureNotice on AppFailure {
  String get notice => switch (this) {
    NetworkFailure() => '인터넷 연결을 확인해 주세요',
    ServerFailure() => '잠시 문제가 생겼어요. 조금 뒤에 다시 해 주세요.',
    GoneFailure() => '이미 지워진 내용이에요',
    InviteExpiredFailure() => '초대 링크가 만료됐어요',
    InviteInvalidFailure() => '쓸 수 없는 초대 링크예요',
    UpdateRequiredFailure() => '새 버전으로 업데이트해 주세요',
    ValidationFailure(:final message) => message,
    SignedOutFailure() => '다시 로그인해 주세요',
  };
}
