import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/app_failure.dart';
import '../../../core/router/routes.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/family_providers.dart';
import 'onboarding_frame.dart';
import 'terms_agreement.dart';

/// 1-2. 가족 만들기: 가족 이름과 내 이름.
class CreateFamilyScreen extends ConsumerStatefulWidget {
  const CreateFamilyScreen({super.key});

  @override
  ConsumerState<CreateFamilyScreen> createState() => _CreateFamilyScreenState();
}

class _CreateFamilyScreenState extends ConsumerState<CreateFamilyScreen> {
  final _familyName = TextEditingController();
  final _myName = TextEditingController();
  String? _familyError;
  String? _nameError;
  bool _allAgreed = false;
  bool _saving = false;

  @override
  void dispose() {
    _familyName.dispose();
    _myName.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    final familyName = _familyName.text.trim();
    final myName = _myName.text.trim();
    setState(() {
      _familyError = familyName.isEmpty ? '가족 이름을 입력해 주세요' : null;
      _nameError = myName.isEmpty ? '내 이름을 입력해 주세요' : null;
    });
    if (_familyError != null || _nameError != null) {
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(familyRepositoryProvider)
          .createFamily(name: familyName, myName: myName);
    } on AppFailure catch (failure) {
      if (mounted) {
        setState(() => _saving = false);
        showErrorBanner(failure.notice);
      }
      return;
    }
    ref.invalidate(currentFamilyProvider);
    if (mounted) {
      context.go(Routes.inviteFamily);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingFrame(
      step: 1,
      title: '우리 가족을\n만들어요',
      actions: [
        PillButton(
          label: '다음',
          loading: _saving,
          onPressed: _allAgreed ? _next : null,
        ),
      ],
      children: [
        UnderlineField(
          label: '가족 이름',
          controller: _familyName,
          hint: '김씨네',
          error: _familyError,
          autofocus: true,
          onChanged: (_) => setState(() => _familyError = null),
        ),
        const SizedBox(height: 28),
        UnderlineField(
          label: '내 이름',
          controller: _myName,
          hint: '김민준',
          helper: '가족은 각자 정한 호칭으로 나를 불러요',
          error: _nameError,
          onChanged: (_) => setState(() => _nameError = null),
        ),
        const SizedBox(height: 32),
        TermsAgreement(onChanged: (all) => setState(() => _allAgreed = all)),
      ],
    );
  }
}
