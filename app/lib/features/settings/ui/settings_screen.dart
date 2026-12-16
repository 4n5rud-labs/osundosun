import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/device/app_update.dart';
import '../../../core/preferences/text_size.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/session.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../family/data/family_models.dart';
import '../../family/family_providers.dart';

/// 오류 알리기 메일을 받을 주소. 빌드할 때 넣는다(AppConfig).
const _supportEmail = AppConfig.supportEmail;

/// 5-13. 가족 설정.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  /// 메일 앱을 열어 제목과 본문 틀을 채운다. 서버에 따로 신고 API를 두지 않은 이유:
  /// 가족 몇 명이 쓰는 앱이라 메일로 충분하고, 사진이나 화면 캡처를 붙이기도 메일이 편하다.
  Future<void> _reportProblem(BuildContext context) async {
    if (_supportEmail.isEmpty) {
      showSuccessToast(context, '아직 문의 메일 주소가 없어요');
      return;
    }
    final mail = Uri(
      scheme: 'mailto',
      path: _supportEmail,
      query: _query({
        'subject': '[오손도손] 오류 알리기',
        'body': '어느 화면에서 무엇을 하다가 생겼는지 적어 주세요.\n\n',
      }),
    );
    final opened = await launchUrl(mail);
    if (!opened && context.mounted) {
      showSuccessToast(context, '메일 앱을 열지 못했어요');
    }
  }

  /// mailto는 공백을 +가 아니라 %20으로 써야 메일 앱이 제대로 읽는다. 그래서 queryParameters 대신 직접 만든다.
  static String _query(Map<String, String> params) => params.entries
      .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
      .join('&');

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final ok = await showConfirmDialog(
      context,
      title: '로그아웃할까요?',
      message: '다시 들어오려면 카카오나 Google로 로그인하면 돼요.',
      confirmLabel: '로그아웃',
      destructive: false,
    );
    if (!ok || !context.mounted) {
      return;
    }
    if (useApi) {
      // 세션이 로그아웃으로 바뀌면 라우터가 시작 화면으로 보낸다.
      await ref.read(sessionProvider.notifier).signOut();
      return;
    }
    context.go(Routes.start);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final family = ref.watch(currentFamilyProvider).value;
    final health = ref.watch(deviceHealthProvider).value ?? const [];
    final textSize = ref.watch(textSizeProvider);
    final release = ref.watch(appUpdateProvider);

    return Scaffold(
      appBar: const AppHeader(title: '가족 설정'),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          if (health.isNotEmpty) ...[
            const SectionTitle('가족 폰 상태'),
            for (final item in health) _DeviceRow(health: item),
            const SectionBand(margin: EdgeInsets.only(top: 12)),
          ],
          const SectionTitle('나와 가족'),
          NavRow(
            title: '내 프로필',
            value: family?.me.realName,
            onTap: () => context.push(Routes.myProfile),
          ),
          NavRow(
            title: '구성원',
            value: family == null ? null : '${family.members.length}명',
            onTap: () => context.push(Routes.members),
          ),
          NavRow(
            title: '가족 이름',
            value: family?.name,
            onTap: () => context.push(Routes.familyName),
          ),
          NavRow(title: '가족 호칭', onTap: () => context.push(Routes.nicknames)),
          NavRow(
            title: '가족 초대',
            onTap: () => context.push(Routes.inviteFromSettings),
          ),
          const SectionBand(margin: EdgeInsets.only(top: 12)),
          const SectionTitle('앱'),
          NavRow(
            title: '알림',
            onTap: () => context.push(Routes.notificationSettings),
          ),
          NavRow(
            title: '글씨 크기',
            value: textSize.label,
            onTap: () => context.push(Routes.textSize),
          ),
          NavRow(
            title: '내 일정 공유',
            onTap: () => context.push(Routes.calendarShare),
          ),
          NavRow(
            title: '사진과 메모 전체 내려받기',
            onTap: () => context.push(Routes.export),
          ),
          NavRow(title: '오류 알리기', onTap: () => _reportProblem(context)),
          // 받을 주소가 있을 때만 보인다. 꼭 필요한 업데이트는 이 줄 대신 업데이트 화면이 막는다.
          if (release != null &&
              release.updateAvailable &&
              (release.downloadUrl ?? '').isNotEmpty)
            NavRow(
              title: '새 버전 ${release.latestVersion}',
              subtitle: release.releaseNotes.isEmpty
                  ? null
                  : release.releaseNotes,
              showChevron: false,
              trailing: const UpdateButton(small: true),
            ),
          NavRow(
            title: '서비스 이용약관',
            onTap: () => context.push(Routes.legal('terms')),
          ),
          NavRow(
            title: '개인정보 수집과 이용',
            onTap: () => context.push(Routes.legal('privacy')),
          ),
          const SectionBand(margin: EdgeInsets.only(top: 12)),
          NavRow(
            title: '로그아웃',
            showChevron: false,
            onTap: () => _logout(context, ref),
          ),
          NavRow(
            title: '탈퇴하기',
            showChevron: false,
            titleStyle: AppText.row.copyWith(color: AppColors.dangerInk),
            onTap: () => context.push(Routes.accountDelete),
          ),
        ],
      ),
    );
  }
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({required this.health});

  final DeviceHealth health;

  @override
  Widget build(BuildContext context) {
    final problems = [
      if (!health.notificationsOn) '알림 꺼짐',
      if (!health.stepsAllowed) '걸음 수 꺼짐',
      if (health.updateNeeded) '업데이트 필요',
    ];

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.rowAvatar),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(
          spacing: 12,
          children: [
            Mascot(color: health.member.color, size: AppSizes.mascotSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(health.member.displayName, style: AppText.rowTitle),
                  Text.rich(
                    TextSpan(
                      style: AppText.caption,
                      children: [
                        TextSpan(text: '${health.lastSeen} 접속'),
                        if (problems.isNotEmpty)
                          TextSpan(
                            text: ', ${problems.join(', ')}',
                            style: const TextStyle(color: AppColors.dangerInk),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
