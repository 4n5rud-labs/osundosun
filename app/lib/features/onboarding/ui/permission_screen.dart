import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_client.dart';
import '../../../core/device/device_sync.dart';
import '../../../core/device/push_service.dart';
import '../../../core/device/steps_sync.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import 'onboarding_frame.dart';

/// 1-7. 알림과 걸음 수 허용. 거절해도 앱은 쓸 수 있다.
/// 알림(FCM) 권한을 먼저, 걸음 수(Health Connect) 권한을 다음에 묻는다. 창이 두 번 뜨는 것은 Android가 따로 묻게 해서다.
/// 묻고 나면 [DeviceSync]로 바로 토큰과 걸음, 권한 상태를 보낸다(가족 폰 상태에 바로 보이게).
class PermissionScreen extends ConsumerStatefulWidget {
  const PermissionScreen({super.key});

  @override
  ConsumerState<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends ConsumerState<PermissionScreen> {
  bool _asking = false;

  Future<void> _allow() async {
    setState(() => _asking = true);
    if (useApi) {
      await ref.read(pushServiceProvider).requestPermission();
      await ref.read(stepsSyncProvider).requestPermission();
      await ref.read(deviceSyncProvider).run(force: true);
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    if (mounted) {
      context.go(Routes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingFrame(
      leading: HeaderLeading.none,
      title: '두 가지만\n허락해 주세요',
      actions: [
        PillButton(label: '허락하기', loading: _asking, onPressed: _allow),
        PillButton(
          label: '나중에',
          tone: ButtonTone.neutral,
          onPressed: () => context.go(Routes.home),
        ),
      ],
      children: const [
        _PermissionRow(
          icon: FlatIconAsset.bell,
          title: '알림',
          body: '가족이 나를 오늘의 한 명으로 고르거나 일정을 올리면 알려 드려요.',
        ),
        SizedBox(height: 24),
        _PermissionRow(
          icon: FlatIconAsset.steps,
          title: '걸음 수',
          body: '함께 걷기에 오늘 걸은 만큼을 더해요. 숫자만 가족에게 보여요.',
        ),
      ],
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.body,
  });

  final FlatIconAsset icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 16,
      children: [
        FlatIcon(icon, size: 52),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(title, style: AppText.bodyStrong),
              Text(
                body,
                style: AppText.body.copyWith(color: AppColors.grey700),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
