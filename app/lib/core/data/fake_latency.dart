/// 목 리포지토리가 실제 네트워크처럼 조금 기다렸다가 답하게 한다.
Future<T> fakeLatency<T>(T Function() body, {int milliseconds = 250}) async {
  await Future<void>.delayed(Duration(milliseconds: milliseconds));
  return body();
}
