import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osondoson/core/data/app_failure.dart';
import 'package:osondoson/core/theme/app_theme.dart';
import 'package:osondoson/core/widgets/app_banner.dart';
import 'package:osondoson/core/widgets/saving_guard.dart';

/// 저장이 실패해도 버튼 로딩이 풀리고 실패 내용이 토스트로 뜨는지 본다.
void main() {
  testWidgets('저장이 실패하면 로딩을 풀고 에러 배너를 띄운다', (tester) async {
    final key = GlobalKey<_ProbeState>();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: _Probe(key: key)),
      ),
    );

    final done = key.currentState!.whileSaving(
      () async => throw const ServerFailure(),
    );
    await tester.pump();
    await done;
    await tester.pump();

    expect(key.currentState!.saving, isFalse);
    expect(AppBanners.current.value?.tone, BannerTone.error);
    AppBanners.hide();
  });

  testWidgets('저장 중에 다시 눌러도 한 번만 한다', (tester) async {
    final key = GlobalKey<_ProbeState>();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: _Probe(key: key)),
      ),
    );
    var runs = 0;
    Future<void> save() => key.currentState!.whileSaving(() async {
      runs++;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });

    final first = save();
    final second = save();
    await tester.pump(const Duration(milliseconds: 20));
    await Future.wait([first, second]);

    expect(runs, 1);
  });
}

class _Probe extends StatefulWidget {
  const _Probe({super.key});

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> with SavingGuard {
  @override
  Widget build(BuildContext context) => const SizedBox();
}
