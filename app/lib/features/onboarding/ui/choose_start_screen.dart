import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/session.dart';
import '../../../core/model/mascot_color.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import 'onboarding_frame.dart';

/// 1-1b. 처음 가입한 뒤 고르기: 새 가족을 만들지, 초대받은 가족에 들어갈지.
///
/// 들어오는 길: 로그인했는데 가족이 없으면 라우터 redirect가 여기로 보낸다(sessionRedirect).
/// 초대 링크(/i/토큰)로 앱을 열었으면 이 화면을 건너뛰고 바로 그 가족으로 간다.
///
/// 뒤로 가기를 두지 않는 이유: 로그인한 상태라 시작 화면으로 돌아가도 redirect가 다시 여기로 보낸다.
/// 계정을 잘못 골랐을 때 빠져나갈 길로 "다른 계정으로 로그인하기"를 둔다.
class ChooseStartScreen extends ConsumerWidget {
  const ChooseStartScreen({super.key});

  Future<void> _switchAccount(BuildContext context, WidgetRef ref) async {
    if (!useApi) {
      context.go(Routes.start);
      return;
    }
    // 로그아웃하면 세션이 바뀌고 라우터가 시작 화면으로 보낸다.
    await ref.read(sessionProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OnboardingFrame(
      leading: HeaderLeading.none,
      title: '어떻게\n시작할까요?',
      actions: [
        PillButton(
          label: '새 가족 만들기',
          onPressed: () => context.push(Routes.createFamily),
        ),
        PillButton(
          label: '초대 링크로 들어가기',
          tone: ButtonTone.neutral,
          onPressed: () => context.push(Routes.joinLink),
        ),
        Center(
          child: TextLink(
            label: '다른 계정으로 로그인하기',
            onPressed: () => _switchAccount(context, ref),
          ),
        ),
      ],
      children: [
        Text(
          '가족 중 한 명이 가족을 만들고 초대 링크를 보내요.\n가족에게 링크를 받았다면 초대 링크로 들어오세요.',
          style: AppText.body.copyWith(color: AppColors.grey700),
        ),
        const SizedBox(height: 40),
        const ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 4,
            children: [
              Mascot(
                color: MascotColor.coral,
                size: 64,
                pose: MascotPose.heart,
              ),
              Mascot(color: MascotColor.sky, size: 80, pose: MascotPose.wave),
              Mascot(color: MascotColor.mint, size: 56, pose: MascotPose.basic),
            ],
          ),
        ),
      ],
    );
  }
}
