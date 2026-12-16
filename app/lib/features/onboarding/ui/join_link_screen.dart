import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/app_failure.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';

/// 1-4. 초대 링크로 들어가기.
///
/// 두 길로 열린다.
/// 1. 링크를 눌러 앱이 열린 경우: 경로 /i/{token}으로 와서 [initialToken]이 있다. 바로 확인한다.
/// 2. 앱을 막 설치해서 링크를 다시 누르기 번거로운 경우: 시작 화면의 "초대 링크를 받았어요"로 와서
///    카톡 메시지를 통째로 붙여넣는다. [InviteLink.tokenFrom]이 글 안에서 토큰을 찾는다.
///
/// 확인이 되면 1-5(JoinProfileScreen)로 토큰과 가족 이름을 넘긴다.
class JoinLinkScreen extends ConsumerStatefulWidget {
  const JoinLinkScreen({super.key, this.initialToken});

  final String? initialToken;

  @override
  ConsumerState<JoinLinkScreen> createState() => _JoinLinkScreenState();
}

class _JoinLinkScreenState extends ConsumerState<JoinLinkScreen> {
  final _text = TextEditingController();
  bool _checking = false;
  String? _error;
  AppFailure? _failure;

  @override
  void initState() {
    super.initState();
    final token = widget.initialToken;
    if (token != null) {
      // 첫 프레임 뒤에 확인해야 context.push가 안전하다.
      WidgetsBinding.instance.addPostFrameCallback((_) => _check(token));
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.isEmpty) {
      setState(() => _error = '복사한 글이 없어요. 카톡에서 초대 메시지를 길게 눌러 복사해 주세요');
      return;
    }
    _text.text = text;
    _submit();
  }

  void _submit() {
    final token = InviteLink.tokenFrom(_text.text);
    if (token == null) {
      setState(() => _error = '초대 링크를 찾지 못했어요. 링크 전체를 붙여넣어 주세요');
      return;
    }
    _check(token);
  }

  Future<void> _check(String token) async {
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      final familyName = await ref
          .read(familyRepositoryProvider)
          .findFamilyByToken(token);
      if (!mounted) {
        return;
      }
      setState(() => _checking = false);
      context.push(
        Routes.joinProfile,
        extra: (token: token, familyName: familyName),
      );
    } on AppFailure catch (failure) {
      setState(() {
        _checking = false;
        _failure = failure;
      });
    }
  }

  void _retry() => setState(() {
    _failure = null;
    _text.clear();
  });

  @override
  Widget build(BuildContext context) {
    final failure = _failure;
    if (failure != null) {
      return Scaffold(
        appBar: const AppHeader(title: ''),
        body: FailureView(failure: failure, onRetry: _retry),
      );
    }
    // 링크를 눌러 들어온 경우에는 붙여넣을 것이 없으니 확인하는 동안 기다림만 보여 준다.
    if (widget.initialToken != null && _checking) {
      return const Scaffold(
        appBar: AppHeader(title: ''),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              CircularProgressIndicator(color: AppColors.primary),
              Text('초대를 확인하는 중이에요', style: AppText.body),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: const AppHeader(title: ''),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.formPadding,
          24,
          AppSizes.formPadding,
          32,
        ),
        children: [
          const Text('받은 초대 링크를\n붙여넣어 주세요', style: AppText.display),
          const SizedBox(height: 8),
          Text(
            '카톡으로 받은 메시지를 그대로 붙여넣어도 돼요.',
            style: AppText.body.copyWith(color: AppColors.grey700),
          ),
          const SizedBox(height: 32),
          UnderlineField(
            label: '초대 링크',
            controller: _text,
            hint: 'https://osondoson.togetherbros.uk/i/...',
            error: _error,
            large: false,
          ),
          const SizedBox(height: 24),
          PillButton(
            label: '복사한 링크 붙여넣기',
            loading: _checking,
            onPressed: _paste,
          ),
          const SizedBox(height: 10),
          PillButton(
            label: '확인하기',
            tone: ButtonTone.neutral,
            onPressed: _checking ? null : _submit,
          ),
        ],
      ),
    );
  }
}
