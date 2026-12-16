import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';

/// 배너 종류. 색과 머무는 시간이 다르다.
enum BannerTone {
  /// 해낸 일(저장했어요, 올렸어요). 어두운 바탕에 초록 체크.
  success,

  /// 하지 못한 일을 짧게 알림(메일 앱을 열지 못했어요). 어두운 바탕에 글만.
  notice,

  /// 실패(사진을 올리지 못했어요). 연한 코랄 바탕에 진한 코랄 글. 조금 더 오래 머문다.
  error,
}

/// 배너 하나의 내용. [AppBanners]가 지금 띄운 것 하나만 들고 있다.
class BannerData {
  const BannerData({
    required this.message,
    required this.tone,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final BannerTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
}

/// 앱 전체 배너. 성공, 안내, 에러를 모두 화면 맨 위(상태 표시줄 바로 아래)에 띄운다.
///
/// 왜 공통 모듈인가: 예전에는 성공은 아래 토스트(SnackBar), 에러는 화면마다 Column 맨 위에 넣은 배너라서
/// 에러가 뜰 때마다 화면 내용과 버튼이 아래로 밀렸다. 이제 모든 알림이 [BannerHost] 한 곳에서
/// 화면 위에 겹쳐 뜨므로 아무것도 움직이지 않는다. Spring으로 치면 화면마다 따로 쓰던 알림을 한 서비스로 모은 것이다.
///
/// 규칙:
/// - 한 번에 하나만. 새 배너가 오면 앞 배너를 바로 바꾼다.
/// - 성공과 안내는 2.5초, 에러는 4초 뒤 사라진다. 눌러도 바로 닫힌다.
/// - 동작(예: "보기", "다시 시도")이 있으면 오른쪽에 굵은 글씨로 둔다.
///
/// context가 없어도 부를 수 있다(main의 전역 오류 처리, 리포지토리 바깥 콜백).
/// 쓰는 곳: feedback.dart의 showSuccessToast, showNoticeToast, showErrorBanner, showAppNotice.
class AppBanners {
  AppBanners._();

  static final current = ValueNotifier<BannerData?>(null);
  static Timer? _timer;

  static void show(BannerData data) {
    _timer?.cancel();
    current.value = data;
    final stay = data.tone == BannerTone.error
        ? const Duration(seconds: 4)
        : const Duration(milliseconds: 2500);
    _timer = Timer(stay, hide);
  }

  static void hide() {
    _timer?.cancel();
    _timer = null;
    current.value = null;
  }
}

/// [AppBanners]가 띄운 배너를 그리는 자리. app.dart의 MaterialApp builder가 앱 전체를 이것으로 감싼다.
/// 화면 위에 겹쳐 그리므로(Stack) 배너가 나타나고 사라져도 화면 배치는 그대로다.
class BannerHost extends StatelessWidget {
  const BannerHost({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: child),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: ValueListenableBuilder<BannerData?>(
              valueListenable: AppBanners.current,
              builder: (context, data, _) => AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, animation) => SlideTransition(
                  position: Tween(
                    begin: const Offset(0, -0.4),
                    end: Offset.zero,
                  ).animate(animation),
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: data == null
                    ? const SizedBox.shrink()
                    : _BannerCard(key: ObjectKey(data), data: data),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({super.key, required this.data});

  final BannerData data;

  @override
  Widget build(BuildContext context) {
    final error = data.tone == BannerTone.error;
    final background = error ? AppColors.dangerWeak : AppColors.grey900;
    final ink = error ? AppColors.dangerInk : AppColors.white;
    final actionInk = error ? AppColors.dangerInk : AppColors.primaryLine;

    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Material(
          color: background,
          elevation: 2,
          shadowColor: AppColors.grey900.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(AppSizes.radiusCard),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppSizes.radiusCard),
            onTap: AppBanners.hide,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  spacing: 10,
                  children: [
                    if (data.tone == BannerTone.success)
                      Container(
                        width: 22,
                        height: 22,
                        decoration: const BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 15,
                          color: AppColors.white,
                        ),
                      ),
                    Expanded(
                      child: Text(
                        data.message,
                        style: AppText.rowTitle.copyWith(color: ink),
                      ),
                    ),
                    if (data.actionLabel != null)
                      GestureDetector(
                        onTap: () {
                          AppBanners.hide();
                          data.onAction?.call();
                        },
                        child: Text(
                          data.actionLabel!,
                          style: AppText.rowTitle.copyWith(
                            color: actionInk,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
