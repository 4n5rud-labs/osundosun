import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/util/korean.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';

/// 5-17. 구성원. 가족을 만든 사람은 내보낼 수 없다.
class MembersScreen extends ConsumerWidget {
  const MembersScreen({super.key});

  Future<void> _remove(BuildContext context, WidgetRef ref, Member m) async {
    final ok = await showConfirmDialog(
      context,
      title: '${withJosa(m.displayName, Josa.eulReul)} 내보낼까요?',
      message: '이 가족의 사진, 일정, 메모를 더는 볼 수 없어요. 다시 들어오려면 새 초대 링크가 필요해요.',
      confirmLabel: '내보내기',
    );
    if (!ok) {
      return;
    }
    await ref.read(familyRepositoryProvider).removeMember(m.id);
    ref.invalidate(currentFamilyProvider);
    if (context.mounted) {
      showSuccessToast(
        context,
        '${withJosa(m.displayName, Josa.eulReul)} 내보냈어요',
      );
    }
  }

  Future<void> _leave(BuildContext context, WidgetRef ref, Family f) async {
    final ok = await showConfirmDialog(
      context,
      title: '${f.name}에서 나갈까요?',
      message: '내가 올린 사진과 글은 가족에게 남고, 나는 더 볼 수 없어요.',
      confirmLabel: '나가기',
    );
    if (!ok) {
      return;
    }
    await ref.read(familyRepositoryProvider).leaveFamily();
    if (context.mounted) {
      context.go(Routes.start);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: const AppHeader(title: '구성원'),
      body: AsyncBody(
        value: ref.watch(currentFamilyProvider),
        builder: (family) => ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            const SizedBox(height: 4),
            for (final member in family.members)
              ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppSizes.rowAvatar,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
                  child: Row(
                    spacing: 12,
                    children: [
                      Mascot(color: member.color, size: AppSizes.mascotSm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            Text(member.displayName, style: AppText.rowTitle),
                            Text(
                              [
                                member.realName,
                                if (member.isOwner) '가족을 만든 사람',
                              ].join(', '),
                              style: AppText.caption,
                            ),
                          ],
                        ),
                      ),
                      // 내보내기는 가족을 만든 사람만 할 수 있다(서버도 403 NOT_FAMILY_OWNER로 막는다).
                      if (family.me.isOwner && !member.isMe)
                        TextLink(
                          label: '내보내기',
                          color: AppColors.grey600,
                          onPressed: () => _remove(context, ref, member),
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: PillButton(
                label: '가족 초대하기',
                tone: ButtonTone.neutral,
                small: true,
                onPressed: () => context.push(Routes.inviteFromSettings),
              ),
            ),
            const SectionBand(margin: EdgeInsets.only(top: 24)),
            NavRow(
              title: '이 가족에서 나가기',
              showChevron: false,
              titleStyle: AppText.row.copyWith(color: AppColors.dangerInk),
              onTap: () => _leave(context, ref, family),
            ),
          ],
        ),
      ),
    );
  }
}
