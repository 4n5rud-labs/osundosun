import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/session.dart';
import '../../../core/data/app_failure.dart';
import '../../../core/model/mascot_color.dart';
import '../../../core/preferences/last_login.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';

/// 1-1. 시작. 소셜 로그인 뒤 처음이면 가족 고르기(만들기 또는 초대받은 가족에 들어가기)로 간다.
///
/// 디자인에는 Apple이 있지만 인증 계획(구글, 카카오 먼저)에 맞춰 Google을 둔다.
/// 카카오를 위에 두는 이유: 가족 대부분이 카카오톡을 쓰고, 초대 링크도 카톡으로 받는다.
/// 지난번에 쓴 방법이 있으면 버튼 아래에 한 줄로 알려 준다([lastLoginProvider]).
///
/// 서버에 붙었을 때(useApi): 로그인에 성공하면 세션이 바뀌고, 라우터 redirect가 갈 곳(초대 링크, 가족 만들기, 홈)을 고른다.
/// 그래서 이 화면은 로그인만 하고 직접 이동하지 않는다.
/// 초대 링크로 열려 주소에 next가 있으면, 로그인하면 그 가족으로 들어간다는 한 줄을 보여 준다.
class StartScreen extends ConsumerStatefulWidget {
  const StartScreen({super.key});

  @override
  ConsumerState<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends ConsumerState<StartScreen> {
  /// 로그인 중인 방법. 그 버튼만 점 세 개로 바꾸고 두 버튼 모두 막는다.
  LoginMethod? _busy;

  Future<void> login(LoginMethod method) async {
    if (!useApi) {
      // 가짜 모드: 로그인 없이 가족 고르기로 간다.
      ref.read(lastLoginProvider.notifier).remember(method);
      context.push(Routes.familyChoice);
      return;
    }
    setState(() => _busy = method);
    try {
      await ref.read(sessionProvider.notifier).signIn(method);
    } on AppFailure catch (failure) {
      if (mounted) {
        showErrorBanner(failure.notice);
      }
    } catch (_) {
      // SDK 오류(카카오 OIDC 꺼짐, 구글 설정 틀림 등). 자세한 이유는 사용자에게 의미가 없어 한 줄로만 알린다.
      if (mounted) {
        showErrorBanner('${method.label} 로그인에 실패했어요. 다시 해 주세요.');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = ref.watch(lastLoginProvider).value;
    final invited = GoRouterState.of(context).uri.queryParameters
        .containsKey('next');

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.formPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 2),
              Text(
                '오손도손',
                textAlign: TextAlign.center,
                style: AppText.display.copyWith(
                  color: AppColors.primary,
                  fontSize: 34,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '멀리 살아도\n우리 가족은 한곳에',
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
                    Mascot(
                      color: MascotColor.coral,
                      size: 64,
                      pose: MascotPose.heart,
                    ),
                    Mascot(
                      color: MascotColor.sky,
                      size: 80,
                      pose: MascotPose.wave,
                    ),
                    Mascot(
                      color: MascotColor.mint,
                      size: 56,
                      pose: MascotPose.basic,
                    ),
                    Mascot(
                      color: MascotColor.yellow,
                      size: 48,
                      pose: MascotPose.celebrate,
                    ),
                  ],
                ),
              ),
              const Spacer(flex: 3),
              PillButton(
                label: '카카오로 시작하기',
                tone: ButtonTone.kakao,
                leading: const _SocialMark('kakao'),
                loading: _busy == LoginMethod.kakao,
                onPressed: _busy == null
                    ? () => login(LoginMethod.kakao)
                    : null,
              ),
              const SizedBox(height: 10),
              PillButton(
                label: 'Google로 시작하기',
                tone: ButtonTone.neutral,
                leading: const _SocialMark('google'),
                loading: _busy == LoginMethod.google,
                onPressed: _busy == null
                    ? () => login(LoginMethod.google)
                    : null,
              ),
              if (invited) ...[
                const SizedBox(height: 12),
                Text(
                  '로그인하면 초대받은 가족으로 들어가요',
                  textAlign: TextAlign.center,
                  style: AppText.caption.copyWith(color: AppColors.primary),
                ),
              ],
              if (last != null && !invited) ...[
                const SizedBox(height: 12),
                Text(
                  '지난번에는 ${last.label}로 들어왔어요',
                  textAlign: TextAlign.center,
                  style: AppText.caption.copyWith(color: AppColors.grey700),
                ),
              ],
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

/// 로그인 버튼 왼쪽의 제공자 로고(assets/social/{name}.svg, 2026-11-05에 받은 에셋).
///
/// 각 회사 가이드대로 색을 바꾸지 않고 원본 그대로 그린다(카카오는 검은 말풍선, 구글은 네 색 G).
/// apple.svg, naver.svg는 흰색 로고라 어두운 버튼용이다. 애플, 네이버 로그인을 붙일 때 쓴다.
class _SocialMark extends StatelessWidget {
  const _SocialMark(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/social/$name.svg',
      width: 18,
      height: 18,
      excludeFromSemantics: true,
    );
  }
}
