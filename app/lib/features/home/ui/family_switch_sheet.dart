import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/family_providers.dart';

/// 5-12. 가족 바꾸기 시트 (본가, 처가처럼 여러 가족).
Future<void> showFamilySwitchSheet(BuildContext context) {
  return showAppSheet<void>(
    context,
    title: '가족 바꾸기',
    builder: (context) => const _FamilySwitchBody(),
  );
}

class _FamilySwitchBody extends ConsumerWidget {
  const _FamilySwitchBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final families = ref.watch(myFamiliesProvider);
    final currentId = ref.watch(currentFamilyProvider).value?.id;

    return AsyncBody(
      value: families,
      onRetry: () => ref.invalidate(myFamiliesProvider),
      builder: (families) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final family in families)
            SheetCheckRow(
              title: family.name,
              subtitle: family.memberText,
              selected: family.id == currentId,
              onTap: () async {
                await ref
                    .read(familyRepositoryProvider)
                    .switchFamily(family.id);
                if (context.mounted) {
                  Navigator.of(context).pop();
                }
              },
            ),
          BottomActionBar(
            children: [
              PillButton(
                label: '새 가족 만들기',
                tone: ButtonTone.neutral,
                onPressed: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  router.push(Routes.createFamily);
                },
              ),
              PillButton(
                label: '초대 링크로 들어가기',
                tone: ButtonTone.neutral,
                onPressed: () {
                  final router = GoRouter.of(context);
                  Navigator.of(context).pop();
                  router.push(Routes.joinLink);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
