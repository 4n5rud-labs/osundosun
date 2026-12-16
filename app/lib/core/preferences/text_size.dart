import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 가족 설정의 글씨 크기. 기본 본문 16 기준으로 18, 21까지 키운다.
enum TextSizeOption {
  normal('기본', 1.0),
  large('크게', 18 / 16),
  extraLarge('아주 크게', 21 / 16);

  const TextSizeOption(this.label, this.scale);

  final String label;
  final double scale;
}

/// 글씨 크기 설정 상태. 글씨 크기 화면이 select를 부르고, TextSizeScope가 watch 한다.
class TextSizeController extends Notifier<TextSizeOption> {
  @override
  TextSizeOption build() => TextSizeOption.normal;

  void select(TextSizeOption option) => state = option;
}

/// 앱 전체 글씨 크기. 지금은 앱을 끄면 기본으로 돌아간다(저장은 아직 없음).
final textSizeProvider = NotifierProvider<TextSizeController, TextSizeOption>(
  TextSizeController.new,
);

/// 앱 글씨 크기와 폰 글씨 배율을 곱하되, 화면이 깨지지 않게 1.3배까지만 키운다.
class TextSizeScope extends ConsumerWidget {
  const TextSizeScope({super.key, required this.child});

  static const maxScale = 1.3;

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final option = ref.watch(textSizeProvider);
    final media = MediaQuery.of(context);
    final systemScale = media.textScaler.scale(16) / 16;
    final scale = (option.scale * systemScale).clamp(1.0, maxScale);

    return MediaQuery(
      data: media.copyWith(textScaler: TextScaler.linear(scale)),
      child: child,
    );
  }
}
