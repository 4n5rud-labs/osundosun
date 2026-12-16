import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/routes.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';
import 'onboarding_frame.dart';

/// 1-6. 가족 호칭 정하기. 내가 부르는 이름이라 나에게만 그렇게 보인다.
class NicknamesScreen extends ConsumerWidget {
  const NicknamesScreen({super.key, this.onboarding = true});

  final bool onboarding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final family = ref.watch(currentFamilyProvider);
    return family.when(
      data: (family) => _NicknamesForm(family: family, onboarding: onboarding),
      loading: () => const Scaffold(body: SkeletonList()),
      error: (error, _) => Scaffold(
        appBar: const AppHeader(title: ''),
        body: AsyncBody(value: family, builder: (_) => const SizedBox()),
      ),
    );
  }
}

class _NicknamesForm extends ConsumerStatefulWidget {
  const _NicknamesForm({required this.family, required this.onboarding});

  final Family family;
  final bool onboarding;

  @override
  ConsumerState<_NicknamesForm> createState() => _NicknamesFormState();
}

class _NicknamesFormState extends ConsumerState<_NicknamesForm>
    with SavingGuard {
  late final Map<String, TextEditingController> _controllers = {
    for (final member in widget.family.others)
      member.id: TextEditingController(text: member.nickname),
  };

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    await whileSaving(() async {
      // 비워 둔 칸은 본명으로 부른다.
      final nicknames = {
        for (final member in widget.family.others)
          member.id: _controllers[member.id]!.text.trim().isEmpty
              ? member.realName
              : _controllers[member.id]!.text.trim(),
      };
      await ref.read(familyRepositoryProvider).updateNicknames(nicknames);
      ref.invalidate(currentFamilyProvider);
      if (!mounted) {
        return;
      }
      if (widget.onboarding) {
        context.go(Routes.permission);
        return;
      }
      showSuccessToast(context, '호칭을 저장했어요');
      context.pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingFrame(
      step: widget.onboarding ? 3 : null,
      leading: widget.onboarding ? HeaderLeading.none : HeaderLeading.back,
      title: '가족을 어떻게\n부를까요?',
      subtitle: '내가 정한 호칭은 나에게만 보여요.',
      actions: [
        PillButton(
          label: widget.onboarding ? '다음' : '저장하기',
          loading: saving,
          onPressed: _save,
        ),
      ],
      children: [
        for (final member in widget.family.others)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 14,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Mascot(color: member.color, size: AppSizes.mascotSm),
                ),
                Expanded(
                  child: UnderlineField(
                    label: member.realName,
                    controller: _controllers[member.id],
                    hint: '엄마, 아빠, 언니',
                  ),
                ),
              ],
            ),
          ),
        if (widget.family.others.isEmpty)
          const Text('아직 들어온 가족이 없어요.', style: AppText.body),
      ],
    );
  }
}
