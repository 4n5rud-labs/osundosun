import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_sizes.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';

/// 5-14. 가족 이름. 가족 바꾸기 시트와 홈 위에 보인다.
class FamilyNameScreen extends ConsumerWidget {
  const FamilyNameScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: const AppHeader(title: '가족 이름'),
      body: AsyncBody(
        value: ref.watch(currentFamilyProvider),
        builder: (family) => _FamilyNameForm(family: family),
      ),
    );
  }
}

class _FamilyNameForm extends ConsumerStatefulWidget {
  const _FamilyNameForm({required this.family});

  final Family family;

  @override
  ConsumerState<_FamilyNameForm> createState() => _FamilyNameFormState();
}

class _FamilyNameFormState extends ConsumerState<_FamilyNameForm>
    with SavingGuard {
  static const maxLength = 12;

  late final _name = TextEditingController(text: widget.family.name);
  String? _error;

  List<String> get _suggestions {
    final surname = widget.family.me.realName.characters.first;
    return ['$surname씨네', '본가', '우리 집'];
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '가족 이름을 입력해 주세요');
      return;
    }
    if (name.characters.length > maxLength) {
      setState(() => _error = '$maxLength자까지 쓸 수 있어요');
      return;
    }
    await whileSaving(() async {
      await ref.read(familyRepositoryProvider).renameFamily(name);
      ref
        ..invalidate(currentFamilyProvider)
        ..invalidate(myFamiliesProvider);
      if (!mounted) {
        return;
      }
      showSuccessToast(context, '가족 이름을 바꿨어요');
      context.pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.formPadding,
            ),
            children: [
              const SizedBox(height: 8),
              UnderlineField(
                label: '가족 이름',
                controller: _name,
                large: true,
                error: _error,
                onChanged: (_) => setState(() => _error = null),
              ),
              const SizedBox(height: 16),
              ChipWrap(
                children: [
                  for (final suggestion in _suggestions)
                    SelectChip(
                      label: suggestion,
                      small: true,
                      selected: _name.text == suggestion,
                      onTap: () => setState(() {
                        _name.text = suggestion;
                        _error = null;
                      }),
                    ),
                ],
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
