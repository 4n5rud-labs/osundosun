import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/model/mascot_color.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';

/// 1-1b. 가족 고르기. 처음 가입해서 아직 가족이 없을 때 로그인 바로 뒤에 온다.
///
/// 새 가족을 만들지, 초대받은 가족에 들어갈지 고른다. 초대 링크(/i/토큰)로 열린 경우에는
/// 라우터가 이 화면을 건너뛰고 그 가족으로 바로 보낸다([sessionRedirect]).
class FamilyChoiceScreen extends StatelessWidget {
  const FamilyChoiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.formPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 2),
              Text(
                '어떻게 시작할까요?',
                textAlign: TextAlign.center,
                style: AppText.display.copyWith(fontSize: 28),
              ),
              const SizedBox(height: 12),
              Text(
                '가족을 새로 만들거나\n초대받은 가족에 들어갈 수 있어요',
                textAlign: TextAlign.center,
                style: AppText.heading.copyWith(color: AppColors.grey700),
              ),
              const SizedBox(height: 40),
              const ExcludeSemantics(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: 4,
                  children: [
                    Mascot(color: MascotColor.coral, size: 64),
                    Mascot(color: MascotColor.sky, size: 80),
                    Mascot(color: MascotColor.mint, size: 56),
                  ],
                ),
              ),
              const Spacer(flex: 3),
              PillButton(
                label: '새 가족 만들기',
                onPressed: () => context.push(Routes.createFamily),
              ),
              const SizedBox(height: 10),
              PillButton(
                label: '초대받은 가족에 들어가기',
                tone: ButtonTone.neutral,
                onPressed: () => context.push(Routes.joinLink),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
