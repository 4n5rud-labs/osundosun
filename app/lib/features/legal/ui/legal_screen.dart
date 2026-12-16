import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../legal_providers.dart';

/// 5-20. 약관 보기. 가입 화면의 "보기"와 가족 설정에서 연다.
class LegalScreen extends ConsumerWidget {
  const LegalScreen({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final document = ref.watch(legalDocumentProvider(slug));

    return Scaffold(
      appBar: AppHeader(title: document.value?.title ?? ''),
      body: AsyncBody(
        value: document,
        onRetry: () => ref.invalidate(legalDocumentProvider(slug)),
        builder: (document) => ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.formPadding,
            4,
            AppSizes.formPadding,
            32,
          ),
          children: [
            for (final line in document.body.split('\n'))
              if (line.trim().isNotEmpty) _line(line.trim()),
          ],
        ),
      ),
    );
  }

  /// 첫 # 제목은 헤더에 이미 있으니 건너뛴다.
  Widget _line(String line) {
    if (line.startsWith('# ')) {
      return const SizedBox.shrink();
    }
    if (line.startsWith('## ')) {
      return Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 6),
        child: Text(line.substring(3), style: AppText.bodyStrong),
      );
    }
    if (line.startsWith('- ')) {
      return Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            const Text('•', style: AppText.body),
            Expanded(child: Text(line.substring(2), style: AppText.body)),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(line, style: AppText.body.copyWith(color: AppColors.grey800)),
    );
  }
}
