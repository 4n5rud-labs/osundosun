import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';
import 'app_banner.dart';

/// 성공 배너: 화면 위쪽, 어두운 바탕에 초록 체크, 2.5초. [actionLabel]이 있으면 "보기" 같은 동작을 둔다.
/// [context]는 예전 호출 모양을 지키려고 받는다. 배너는 [AppBanners]가 앱 전체에 하나만 띄운다.
void showSuccessToast(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
}) {
  AppBanners.show(
    BannerData(
      message: message,
      tone: BannerTone.success,
      actionLabel: actionLabel,
      onAction: onAction,
    ),
  );
}

/// 앱 전체의 ScaffoldMessenger. 배너는 이제 [AppBanners]가 띄우지만, 시스템 SnackBar를 쓰는 위젯을 위해 남겨 둔다.
final appMessengerKey = GlobalKey<ScaffoldMessengerState>();

/// 안내 배너: 성공 배너와 같은 자리, 체크 없이 글만. 할 수 없었던 일을 짧게 알린다.
void showNoticeToast(BuildContext context, String message) {
  showAppNotice(message);
}

/// context 없이 안내 배너를 띄운다. 쓰는 곳: main의 PlatformDispatcher.onError(화면이 잡지 않은 서버 실패).
void showAppNotice(String message) {
  AppBanners.show(BannerData(message: message, tone: BannerTone.notice));
}

/// 에러 배너: 연한 코랄, 4초. 사진 올리기 실패처럼 다시 해 볼 수 있으면 [actionLabel]로 "다시 시도"를 둔다.
void showErrorBanner(
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
}) {
  AppBanners.show(
    BannerData(
      message: message,
      tone: BannerTone.error,
      actionLabel: actionLabel,
      onAction: onAction,
    ),
  );
}

/// 확인 창. 지우기, 나가기, 내보내기처럼 되돌릴 수 없을 때만 띄운다.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = '취소',
  bool destructive = true,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) {
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 39),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Text(title, style: AppText.cardTitle),
              Text(
                message,
                style: AppText.row.copyWith(color: AppColors.grey700),
              ),
              const SizedBox(height: 12),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: _DialogButton(
                      label: cancelLabel,
                      background: AppColors.grey100,
                      foreground: AppColors.grey700,
                      onTap: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  Expanded(
                    child: _DialogButton(
                      label: confirmLabel,
                      background: destructive
                          ? AppColors.danger
                          : AppColors.primary,
                      foreground: AppColors.white,
                      onTap: () => Navigator.of(context).pop(true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return result ?? false;
}

class _DialogButton extends StatelessWidget {
  const _DialogButton({
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final String label;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: AppSizes.buttonHeightSmall,
          child: Center(
            child: Text(
              label,
              style: AppText.bodyStrong.copyWith(color: foreground),
            ),
          ),
        ),
      ),
    );
  }
}

/// 불러오는 중: 목록 모양 회색 칸. 0.5초가 지나야 보여서 짧은 로딩엔 깜빡이지 않는다.
class SkeletonList extends StatefulWidget {
  const SkeletonList({super.key, this.rows = 4});

  final int rows;

  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() => _visible = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) {
      return const SizedBox.shrink();
    }
    const widths = [180.0, 140.0, 200.0, 160.0];
    return Semantics(
      label: '불러오는 중',
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.pagePadding,
          vertical: 8,
        ),
        child: Column(
          children: [
            for (var i = 0; i < widget.rows; i++)
              SizedBox(
                height: 64,
                child: Row(
                  spacing: 14,
                  children: [
                    const _Bone(width: 40, height: 40, radius: 20),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 8,
                      children: [
                        _Bone(width: widths[i % widths.length], height: 14),
                        _Bone(
                          width: widths[i % widths.length] * 0.6,
                          height: 10,
                        ),
                      ],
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

class _Bone extends StatelessWidget {
  const _Bone({required this.width, required this.height, double? radius})
    : radius = radius ?? height / 2;

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.grey100,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
