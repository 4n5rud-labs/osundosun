import 'package:flutter/widgets.dart';

import '../data/app_failure.dart';
import 'feedback.dart';

/// 저장 버튼이 있는 화면의 공통 처리. Spring으로 치면 저장 메서드에 붙인 AOP 하나다.
///
/// [whileSaving]이 하는 일:
/// - [saving]을 켜서 버튼을 로딩으로 바꾸고, 두 번 눌러 두 번 저장되는 것을 막는다.
/// - 서버가 실패(AppFailure)를 돌려주면 그 내용을 에러 배너로 알린다. 입력한 내용은 화면에 그대로 남는다.
/// - 성공이든 실패든 끝나면 [saving]을 끈다. 예전에는 실패하면 버튼이 계속 돌아서 다시 누를 수 없었다.
///
/// 성공하면 보통 화면을 닫으므로 끄는 일은 화면이 남아 있을 때(mounted)만 한다.
/// AppFailure가 아닌 오류(진짜 버그)는 잡지 않고 위로 던져 개발 중에 드러나게 한다.
///
/// 쓰는 곳: 메모, 투표, 버킷, 일정, 기념일, 위시, 폴더, 상태, 설정 화면들의 저장 버튼.
mixin SavingGuard<T extends StatefulWidget> on State<T> {
  bool saving = false;

  Future<void> whileSaving(Future<void> Function() body) async {
    if (saving) {
      return;
    }
    setState(() => saving = true);
    try {
      await body();
    } on AppFailure catch (failure) {
      if (mounted) {
        showErrorBanner(failure.notice);
      }
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }
}
