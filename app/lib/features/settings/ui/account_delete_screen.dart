import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/session.dart';
import '../../../core/data/app_failure.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';

/// 5-18. 탈퇴하기. 무엇이 사라지는지 먼저 보여 주고, 확인을 받아야 버튼이 켜진다.
class AccountDeleteScreen extends ConsumerStatefulWidget {
  const AccountDeleteScreen({super.key});

  @override
  ConsumerState<AccountDeleteScreen> createState() =>
      _AccountDeleteScreenState();
}

class _AccountDeleteScreenState extends ConsumerState<AccountDeleteScreen> {
  static const _consequences = [
    '내 프로필과 가족 호칭이 지워져요.',
    '공유한 개인 일정, 상태, 걸음 수, 위시리스트가 지워져요.',
    '내가 올린 사진, 메모, 가족 일정, 버킷리스트는 가족에게 남아요. 지우고 싶은 것은 탈퇴 전에 지워 주세요.',
    '같은 계정으로 다시 가입해도 지금 기록은 돌아오지 않아요.',
  ];

  bool _confirmed = false;
  bool _deleting = false;

  Future<void> _delete() async {
    setState(() => _deleting = true);
    if (useApi) {
      try {
        await ref.read(sessionProvider.notifier).withdraw();
      } on AppFailure catch (failure) {
        if (mounted) {
          setState(() => _deleting = false);
          showErrorBanner(failure.notice);
        }
        return;
      }
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
    // 토스트는 앱 전체 메신저에 띄운다. 세션이 바뀌어 라우터가 이 화면을 치우면 화면 context가 사라져서다.
    showAppNotice('탈퇴했어요. 그동안 고마웠어요.');
    if (mounted && !useApi) {
      context.go(Routes.start);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppHeader(title: '탈퇴하기'),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.formPadding,
                8,
                AppSizes.formPadding,
                24,
              ),
              children: [
                const Text('탈퇴하면 이렇게 돼요', style: AppText.title),
                const SizedBox(height: 20),
                for (final line in _consequences)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 10,
                      children: [
                        Container(
                          width: 5,
                          height: 5,
                          margin: const EdgeInsets.only(top: 10),
                          decoration: const BoxDecoration(
                            color: AppColors.grey600,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Expanded(child: Text(line, style: AppText.body)),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                SoftPanel(
                  color: AppColors.grey50,
                  onTap: () => setState(() => _confirmed = !_confirmed),
                  child: Row(
                    spacing: 12,
                    children: [
                      CheckDot(selected: _confirmed),
                      const Expanded(
                        child: Text('위 내용을 확인했어요', style: AppText.bodyStrong),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          BottomActionBar(
            children: [
              PillButton(
                label: '탈퇴하기',
                tone: ButtonTone.danger,
                loading: _deleting,
                onPressed: _confirmed ? _delete : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
