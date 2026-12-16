import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/model/mascot_color.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';

/// 5-15. 내 프로필. 사진 없이 먼지 캐릭터 색만 고른다.
class MyProfileScreen extends ConsumerWidget {
  const MyProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: const AppHeader(title: '내 프로필'),
      body: AsyncBody(
        value: ref.watch(myProfileProvider),
        builder: (profile) => _ProfileForm(profile: profile),
      ),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm({required this.profile});

  final MyProfile profile;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> with SavingGuard {
  late final _name = TextEditingController(text: widget.profile.realName);
  late MascotColor _color = widget.profile.color;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '이름을 입력해 주세요');
      return;
    }
    await whileSaving(() async {
      await ref
          .read(familyRepositoryProvider)
          .updateMyProfile(MyProfile(realName: name, color: _color));
      ref
        ..invalidate(myProfileProvider)
        ..invalidate(currentFamilyProvider);
      if (!mounted) {
        return;
      }
      showSuccessToast(context, '프로필을 저장했어요');
      context.pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              const SizedBox(height: 12),
              Center(
                child: Mascot(
                  color: _color,
                  size: AppSizes.mascotLg,
                  pose: MascotPose.wave,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 12,
                children: [
                  for (final color in MascotColor.values)
                    _ColorDot(
                      color: color,
                      selected: color == _color,
                      onTap: () => setState(() => _color = color),
                    ),
                ],
              ),
              const SizedBox(height: 28),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.formPadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UnderlineField(
                      label: '내 이름',
                      controller: _name,
                      helper: '가족은 각자 정한 호칭으로 나를 불러요',
                      error: _error,
                      onChanged: (_) => setState(() => _error = null),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        BottomActionBar(
          children: [
            PillButton(label: '저장하기', loading: saving, onPressed: _save),
          ],
        ),
      ],
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final MascotColor color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '${color.label} 색',
      child: InkResponse(
        onTap: onTap,
        radius: 28,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: AppSizes.minTap,
          height: AppSizes.minTap,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? AppColors.grey900 : Colors.transparent,
              width: 2,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color.body,
              shape: BoxShape.circle,
            ),
            child: selected
                ? const Icon(Icons.check_rounded, color: AppColors.white)
                : null,
          ),
        ),
      ),
    );
  }
}
