// 개발용: 화면을 PNG로 떠서 눈으로 확인한다. flutter test test/shots --update-goldens
@Tags(['shots'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osondoson/app.dart';
import 'package:osondoson/core/router/app_router.dart';
import 'package:osondoson/core/router/routes.dart';

Future<void> _loadFonts() async {
  final loader = FontLoader('Pretendard');
  for (final weight in ['Regular', 'SemiBold', 'Bold']) {
    final bytes = File('assets/fonts/Pretendard-$weight.otf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
  final icons = FontLoader('MaterialIcons');
  final iconFile = File(
    '${Platform.environment['FLUTTER_ROOT'] ?? '/home/claude/flutter'}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (iconFile.existsSync()) {
    icons.addFont(
      Future.value(ByteData.view(iconFile.readAsBytesSync().buffer)),
    );
    await icons.load();
  }
}

const _shots = {
  'start': Routes.start,
  'home': Routes.home,
  'calendar': Routes.calendar,
  'album': Routes.album,
  'more': Routes.more,
  'steps': Routes.steps,
  'memo': Routes.memoBoard,
  'poll': '/poll/poll-dinner',
  'settings': Routes.settings,
  'join': Routes.joinLink,
  'invite': Routes.inviteFamily,
  'profile': Routes.myProfile,
};

void main() {
  testWidgets('screens', (tester) async {
    await tester.runAsync(_loadFonts);
    tester.view.physicalSize = const Size(360 * 2, 740 * 2);
    tester.view.devicePixelRatio = 2;
    final container = ProviderContainer();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const OsondosonApp(),
      ),
    );
    final router = container.read(appRouterProvider);
    for (final MapEntry(:key, :value) in _shots.entries) {
      router.go(value);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.runAsync(() async {
        for (final element in find.byType(Image).evaluate()) {
          final image = element.widget as Image;
          await precacheImage(image.image, element);
        }
      });
      await tester.pump(const Duration(milliseconds: 100));
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('out/$key.png'),
      );
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    container.dispose();
  });
}
