import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osondoson/app.dart';
import 'package:osondoson/core/preferences/text_size.dart';
import 'package:osondoson/core/router/app_router.dart';
import 'package:osondoson/core/router/routes.dart';
import 'package:osondoson/features/family/data/fake_family_repository.dart';

/// 모든 화면을 한 번씩 열어서 예외나 넘침(overflow) 없이 그려지는지 본다.
/// 목 데이터의 id를 쓰므로 Fake 리포지토리를 바꾸면 여기 id도 같이 바꾼다.
final _routes = <String>[
  Routes.start,
  Routes.familyChoice,
  Routes.createFamily,
  Routes.inviteFamily,
  Routes.inviteFromSettings,
  Routes.joinLink,
  Routes.inviteLink('k3Vq9xTz0bLm2RfWc7YhNa'),
  Routes.onboardingNicknames,
  Routes.permission,
  Routes.home,
  Routes.statusPicker,
  Routes.familyStatus,
  Routes.dailyPick,
  Routes.dailyPickResult('2026-10-26'),
  Routes.dailyPickResult('2026-10-25'),
  Routes.pickHistory,
  Routes.notifications,
  Routes.notificationSettings,
  Routes.calendar,
  Routes.eventDetail('e-family-dinner'),
  Routes.eventAdd,
  Routes.eventEdit('e-dad-checkup'),
  Routes.calendarShare,
  Routes.anniversaries,
  Routes.anniversaryAdd,
  Routes.anniversaryEdit('a-wedding'),
  Routes.anniversaryEdit('a-dad-birthday'),
  Routes.wishlist,
  Routes.wishDetail('w1'),
  Routes.wishAdd,
  Routes.wishEdit('w7'),
  Routes.album,
  Routes.folderNew,
  Routes.folderDetail('folder-gangneung'),
  Routes.photoDetail('p1'),
  Routes.photoComments('p1'),
  Routes.photoUpload,
  Routes.dailyPhotos,
  Routes.folderDetail('folder-bucket'),
  Routes.bucketList,
  Routes.bucketDetail('b-jeju'),
  Routes.bucketAdd,
  Routes.bucketEdit('b-jirisan'),
  Routes.bucketDone('b-jeju'),
  Routes.more,
  Routes.steps,
  Routes.stepGoal,
  Routes.memoBoard,
  Routes.memoView('memo-wifi'),
  Routes.memoView('memo-door'),
  Routes.memoNew,
  Routes.memoEdit('memo-wifi'),
  Routes.pollList,
  Routes.poll('poll-dinner'),
  Routes.poll('poll-color'),
  Routes.pollCreate,
  Routes.settings,
  Routes.familyName,
  Routes.myProfile,
  Routes.textSize,
  Routes.members,
  Routes.accountDelete,
  Routes.export,
  Routes.legal('terms'),
  Routes.legal('privacy'),
  Routes.nicknames,
  Routes.updateRequired,
  Routes.memoView('memo-none'),
];

Future<void> _openAll(WidgetTester tester, TextSizeOption textSize) async {
  tester.view.physicalSize = const Size(360 * 3, 740 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final container = ProviderContainer();
  addTearDown(container.dispose);
  container.read(textSizeProvider.notifier).select(textSize);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const OsondosonApp(),
    ),
  );
  final router = container.read(appRouterProvider);

  // 화면마다 오류를 모아 두었다가 마지막에 한꺼번에 보여 준다.
  final problems = <String>[];
  var current = '';
  final original = FlutterError.onError;
  FlutterError.onError = (details) {
    final summary = details.exceptionAsString().split('\n').first;
    final where = details.context?.toDescription() ?? '';
    problems.add('$current: $summary ($where) ${_firstLibFrame(details)}');
  };
  addTearDown(() => FlutterError.onError = original);

  for (final route in _routes) {
    current = route;
    router.go(route);
    // 가짜 지연(250ms)과 스켈레톤 애니메이션이 있어 pumpAndSettle 대신 시간을 넘긴다.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
  }
  FlutterError.onError = original;
  // 토스트와 가짜 지연 타이머가 끝나도록 화면을 비우고 시간을 넘긴다.
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 5));
  expect(problems, isEmpty, reason: problems.toSet().join('\n'));
}

String _firstLibFrame(FlutterErrorDetails details) {
  final pattern = RegExp(r'lib/[\w/]+\.dart:\d+');
  final match =
      pattern.firstMatch(details.toString()) ??
      pattern.firstMatch(details.stack.toString());
  return match?.group(0) ?? '';
}

void main() {
  testWidgets('모든 화면이 기본 글씨 크기로 그려진다', (tester) async {
    await _openAll(tester, TextSizeOption.normal);
  });

  testWidgets('모든 화면이 아주 큰 글씨로도 넘치지 않는다', (tester) async {
    await _openAll(tester, TextSizeOption.extraLarge);
  });

  // 가족 수 끝값. 2명(가장 작은 가족)과 22명(20명 넘는 큰 가족)에서 모든 화면을 연다.
  for (final size in [2, 22]) {
    for (final textSize in [TextSizeOption.normal, TextSizeOption.extraLarge]) {
      testWidgets('가족 $size명, ${textSize.name} 글씨에서 모든 화면이 그려진다', (
        tester,
      ) async {
        FakeFamilyRepository.debugFamilySize = size;
        addTearDown(() => FakeFamilyRepository.debugFamilySize = null);
        await _openAll(tester, textSize);
      });
    }
  }
}
