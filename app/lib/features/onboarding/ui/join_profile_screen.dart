import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/app_failure.dart';
import '../../../core/router/routes.dart';
import '../../../core/util/korean.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/family_providers.dart';
import 'onboarding_frame.dart';
import 'terms_agreement.dart';

/// 초대 링크 화면(JoinLinkScreen)이 넘겨주는 값. 토큰은 들어가기(accept)에 다시 쓴다.
typedef JoinTarget = ({String token, String familyName});

/// 1-5. 초대받아 들어올 때: 내 이름과 약관 동의.
class JoinProfileScreen extends ConsumerStatefulWidget {
  const JoinProfileScreen({super.key, required this.target});

  final JoinTarget target;

  @override
  ConsumerState<JoinProfileScreen> createState() => _JoinProfileScreenState();
}

class _JoinProfileScreenState extends ConsumerState<JoinProfileScreen> {
  final _name = TextEditingController();
  bool _allAgreed = false;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = '내 이름을 입력해 주세요');
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(familyRepositoryProvider)
          .joinFamily(token: widget.target.token, myName: name);
    } on AppFailure catch (failure) {
      // 링크가 그새 만료됐거나 인터넷이 끊겼다. 버튼을 다시 누를 수 있게 돌려놓는다.
      if (mounted) {
        setState(() => _saving = false);
        showErrorBanner(failure.notice);
      }
      return;
    }
    ref.invalidate(currentFamilyProvider);
    if (mounted) {
      context.go(Routes.onboardingNicknames);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingFrame(
      title: '${withJosa(widget.target.familyName, Josa.euroRo)}\n들어가요',
      actions: [
        PillButton(
          label: '들어가기',
          loading: _saving,
          onPressed: _allAgreed ? _join : null,
        ),
      ],
      children: [
        UnderlineField(
          label: '내 이름',
          controller: _name,
          hint: '김민지',
          helper: '가족은 각자 정한 호칭으로 나를 불러요',
          error: _error,
          autofocus: true,
          onChanged: (_) => setState(() => _error = null),
        ),
        const SizedBox(height: 32),
        TermsAgreement(onChanged: (all) => setState(() => _allAgreed = all)),
      ],
    );
  }
}
