import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../device/app_update.dart';
import 'buttons.dart';
import 'feedback.dart';

/// "업데이트하기" 버튼. 누르면 새 APK를 받고 설치 창을 연다. 받는 동안 퍼센트를 보여 준다.
///
/// 쓰는 곳: 업데이트 화면(FailureView의 UpdateRequiredFailure), 가족 설정의 "새 버전 받기"([small]).
class UpdateButton extends ConsumerStatefulWidget {
  const UpdateButton({super.key, this.small = false});

  final bool small;

  @override
  ConsumerState<UpdateButton> createState() => _UpdateButtonState();
}

class _UpdateButtonState extends ConsumerState<UpdateButton> {
  /// 받는 중이면 0에서 1, 아니면 null.
  double? _progress;

  Future<void> _install() async {
    setState(() => _progress = 0);
    final opened = await ref
        .read(appUpdateProvider.notifier)
        .install(
          onProgress: (value) {
            if (mounted) {
              setState(() => _progress = value);
            }
          },
        );
    if (!mounted) {
      return;
    }
    setState(() => _progress = null);
    if (!opened) {
      showSuccessToast(context, '새 버전을 받지 못했어요. 잠시 뒤에 다시 눌러 주세요');
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = _progress;
    return PillButton(
      label: progress == null ? '업데이트하기' : '받는 중 ${(progress * 100).round()}%',
      small: widget.small,
      expand: !widget.small,
      onPressed: progress == null ? _install : null,
    );
  }
}
