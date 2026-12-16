import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';

enum HeaderLeading { back, close, none }

/// 높이 56 헤더. 뒤로 가기(&lt;) 또는 닫기(X), 가운데 제목, 오른쪽 동작.
class AppHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppHeader({
    super.key,
    this.title,
    this.leading = HeaderLeading.back,
    this.actions = const [],
    this.onLeading,
    this.background = AppColors.white,
    this.foreground = AppColors.grey900,
  });

  final String? title;
  final HeaderLeading leading;
  final List<Widget> actions;
  final VoidCallback? onLeading;
  final Color background;
  final Color foreground;

  @override
  Size get preferredSize => const Size.fromHeight(AppSizes.headerHeight);

  @override
  Widget build(BuildContext context) {
    void pop() {
      if (onLeading != null) {
        onLeading!();
        return;
      }
      if (context.canPop()) {
        context.pop();
      }
    }

    // 뒤로와 닫기는 줄 위의 글자 대신 동그란 버튼으로 둔다. 하단 탭의 알약 바, 탭 머리의 알약 묶음과 같은 둥근 말투.
    final Widget? leadingButton = switch (leading) {
      HeaderLeading.back => _RoundHeaderButton(
        tooltip: '뒤로',
        icon: Icons.arrow_back_ios_new_rounded,
        iconSize: 18,
        background: background,
        foreground: foreground,
        onPressed: pop,
      ),
      HeaderLeading.close => _RoundHeaderButton(
        tooltip: '닫기',
        icon: Icons.close_rounded,
        iconSize: 22,
        background: background,
        foreground: foreground,
        onPressed: pop,
      ),
      HeaderLeading.none => null,
    };

    return AppBar(
      backgroundColor: background,
      foregroundColor: foreground,
      automaticallyImplyLeading: false,
      leading: leadingButton,
      leadingWidth: 60,
      titleSpacing: 0,
      title: title == null
          ? null
          : Text(
              title!,
              style: AppText.headerTitle.copyWith(color: foreground),
            ),
      actions: [...actions, const SizedBox(width: 8)],
    );
  }
}

/// 머리의 동그란 뒤로/닫기 버튼. 흰 바탕이면 연한 회색 동그라미, 색 바탕이면 반투명 흰 동그라미.
class _RoundHeaderButton extends StatelessWidget {
  const _RoundHeaderButton({
    required this.tooltip,
    required this.icon,
    required this.iconSize,
    required this.background,
    required this.foreground,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final double iconSize;
  final Color background;
  final Color foreground;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final fill = background == AppColors.white
        ? AppColors.grey100
        : AppColors.white.withValues(alpha: 0.22);
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          style: IconButton.styleFrom(
            backgroundColor: fill,
            foregroundColor: foreground,
            fixedSize: const Size.square(40),
            minimumSize: const Size.square(40),
            padding: EdgeInsets.zero,
          ),
          icon: Icon(icon, size: iconSize),
        ),
      ),
    );
  }
}

/// 탭 첫 화면용 머리. 줄로 그은 상단바 대신, 바탕 없이 왼쪽에 큰 제목만 두고
/// 오른쪽 동작은 연보라 알약 하나에 모아 떠 있게 한다(하단 탭의 알약 바와 짝).
/// 그래서 화면 위쪽이 "바"가 아니라 내용의 첫 줄처럼 읽힌다.
class TabHeader extends StatelessWidget implements PreferredSizeWidget {
  const TabHeader({super.key, required this.title, this.actions = const []});

  final Widget title;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(AppSizes.headerHeight);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SizedBox(
        height: AppSizes.headerHeight,
        child: Padding(
          padding: const EdgeInsets.only(left: 20, right: 12),
          child: Row(
            children: [
              Expanded(
                child: DefaultTextStyle.merge(
                  style: AppText.title,
                  child: title,
                ),
              ),
              if (actions.isNotEmpty)
                DecoratedBox(
                  decoration: const ShapeDecoration(
                    color: AppColors.primaryTint,
                    shape: StadiumBorder(
                      side: BorderSide(color: AppColors.primaryWeak),
                    ),
                  ),
                  child: IconTheme.merge(
                    data: const IconThemeData(color: AppColors.grey800),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: actions,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 새 소식 점이 붙은 알림 버튼.
class BellButton extends StatelessWidget {
  const BellButton({super.key, required this.onPressed, this.hasNew = false});

  final VoidCallback onPressed;
  final bool hasNew;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: hasNew ? '알림, 새 소식 있음' : '알림',
      onPressed: onPressed,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.notifications_none_rounded, size: 26),
          if (hasNew)
            Positioned(
              right: 1,
              top: 1,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: AppColors.heart,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.white, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
