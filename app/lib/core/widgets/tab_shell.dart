import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:go_router/go_router.dart';

import '../router/routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';
import 'flat_icon.dart';
import 'sheets.dart';

/// 하단 탭: 홈, 캘린더, (올리기), 앨범, 전체.
///
/// 디자인(2026-11-05 확정):
/// - 바는 화면 아래와 양옆에 붙은 흰 판. 위 모서리만 둥글고, 위로 퍼지는 옅은 그림자로 내용과 나눈다.
/// - 고른 탭 아이콘 뒤에는 먼지 캐릭터 몸과 같은 몽글몽글한 연보라 모양이 깔리고, 탭을 바꾸면 옆 칸으로
///   통통 튀듯 미끄러진다. 흔한 알약 대신 앱 캐릭터의 실루엣을 써서 이 앱에서만 보이는 탭바가 되게 했다.
/// - 아이콘은 보라 두 톤 그림(assets/icons/nav_*.png). 고른 칸만 원래 색, 나머지는 회색으로 바꾼다.
///   탭마다 다른 색을 쓰는 세트도 비교했지만, 탭을 옮길 때마다 바 색이 바뀌어 보라 한 가지로 정했다.
/// - 가운데 버튼도 먼지 모양이다. 진한 보라(동작 색)에 흰 +.
///   누르면 "무엇을 올릴까요" 시트가 열린다(내 상태, 사진, 일정, 메모). 앱에서 가장 자주 하는 일 네 가지다.
/// - 라벨은 남긴다. 부모님 세대가 아이콘만으로는 탭을 헷갈려 한다.
///
/// 쓰는 곳: app_router의 StatefulShellRoute.
class TabShell extends StatelessWidget {
  const TabShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  /// true면 그림 아이콘(assets/icons/nav_home.png 등 4개), false면 Material 아이콘.
  /// 그림을 갈아 끼우는 동안 잠시 Material로 돌려 볼 수 있게 남겨 둔 스위치다.
  static const navArtReady = true;

  static const _tabs = [
    _Tab('홈', 'home', Icons.home_outlined, Icons.home_rounded),
    _Tab(
      '캘린더',
      'calendar',
      Icons.calendar_today_outlined,
      Icons.calendar_today_rounded,
    ),
    _Tab('앨범', 'album', Icons.photo_outlined, Icons.photo_rounded),
    _Tab('전체', 'more', Icons.menu_rounded, Icons.menu_rounded),
  ];

  /// 바 안의 칸 수. 탭 넷과 가운데 버튼 하나.
  static const _slots = 5;

  /// 탭 번호를 칸 번호로. 가운데(2번 칸)는 올리기 버튼이 차지한다.
  static int _slotOf(int tab) => tab < 2 ? tab : tab + 1;

  @override
  Widget build(BuildContext context) {
    final index = shell.currentIndex;
    void go(int i) => shell.goBranch(i, initialLocation: i == index);

    return Scaffold(
      body: shell,
      backgroundColor: AppColors.white,
      bottomNavigationBar: _DustBar(index: index, onTap: go),
    );
  }
}

/// 붙은 흰 바 + 먼지 표시 + 가운데 올리기. 2026-11-05 세 시안 중 먼지 카드를 고르고, 바를 화면에 붙였다.
class _DustBar extends StatelessWidget {
  const _DustBar({required this.index, required this.onTap});

  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    Widget item(int i) => Expanded(
      child: _TabItem(
        tab: TabShell._tabs[i],
        selected: i == index,
        onTap: () => onTap(i),
      ),
    );

    // 화면 아래와 양옆에 붙은 흰 바(2026-11-05: 떠 있지 않게). 위 모서리만 둥글고,
    // 내용과 경계는 위로 퍼지는 옅은 그림자로 나눈다. 아래 시스템 바 높이만큼 흰색으로 늘린다.
    return _AddButtonHitArea(
      lift: _AddButton.lift,
      halfWidth: _AddButton._size / 2,
      child: Container(
        padding: EdgeInsets.only(bottom: bottomInset),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          boxShadow: [
            BoxShadow(
              color: Color(0x12191F28),
              blurRadius: 16,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: SizedBox(
          height: 68,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // 칸이 5개라 정렬값은 -1, -0.5, 0, 0.5, 1. 가운데(0)는 올리기 버튼 자리.
              AnimatedAlign(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutBack,
                alignment: Alignment(-1 + TabShell._slotOf(index) * 0.5, -0.73),
                child: const FractionallySizedBox(
                  widthFactor: 1 / TabShell._slots,
                  child: Center(
                    // 탭마다 색을 바꾸지 않고 연보라 하나로 맞춘다(2026-11-05: 색 통일).
                    child: CustomPaint(
                      size: Size(46, 34),
                      painter: DustBlobPainter(AppColors.primaryWeak),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  item(0),
                  item(1),
                  const Expanded(child: _AddButton()),
                  item(2),
                  item(3),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 가운데 올리기 버튼이 바 위로 튀어나온 부분도 눌리게 한다.
///
/// 왜 필요한가: 버튼은 Transform으로 위로 올려 그렸지만, Flutter는 부모 상자(바) 밖을 누르면 자식에게 묻지 않는다.
/// 그래서 버튼 윗부분 9px은 보이는데 눌리지 않았다. 바 위 [lift]px 안에서, 가운데 버튼 폭([halfWidth]의 두 배) 안을 누르면
/// 바 맨 윗줄을 누른 것으로 바꿔 넘긴다. 그 자리는 버튼이 덮고 있으므로 버튼이 받는다. 양옆 탭 위는 바꾸지 않는다.
class _AddButtonHitArea extends SingleChildRenderObjectWidget {
  const _AddButtonHitArea({
    required this.lift,
    required this.halfWidth,
    required super.child,
  });

  final double lift;
  final double halfWidth;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderAddButtonHitArea(lift, halfWidth);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderAddButtonHitArea renderObject,
  ) {
    renderObject
      ..lift = lift
      ..halfWidth = halfWidth;
  }
}

class _RenderAddButtonHitArea extends RenderProxyBox {
  _RenderAddButtonHitArea(this.lift, this.halfWidth);

  double lift;
  double halfWidth;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final center = size.width / 2;
    final overButton =
        position.dy < 0 &&
        position.dy >= -lift &&
        (position.dx - center).abs() <= halfWidth;
    if (overButton) {
      return super.hitTest(result, position: Offset(position.dx, 0));
    }
    return super.hitTest(result, position: position);
  }
}

/// 고르지 않은 탭 그림 아이콘을 회색으로 바꾸는 필터(밝기만 남기는 표준 가중치).
const _greyscale = ColorFilter.matrix(<double>[
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0, 0, 0, 1, 0,
]);

class _Tab {
  const _Tab(this.label, this.asset, this.icon, this.active);

  final String label;

  /// 그림 파일 이름 조각. assets/icons/nav_(이 값).png
  final String asset;
  final IconData icon;
  final IconData active;
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final _Tab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Widget icon;
    if (TabShell.navArtReady) {
      final image = Image.asset(
        'assets/icons/nav_${tab.asset}.png',
        width: 28,
        height: 28,
        excludeFromSemantics: true,
      );
      // 고른 칸만 원래 보라, 나머지는 회색으로 바꿔 지금 어느 탭인지 한눈에 보이게 한다.
      if (selected) {
        icon = image;
      } else {
        icon = Opacity(
          opacity: 0.55,
          child: ColorFiltered(colorFilter: _greyscale, child: image),
        );
      }
    } else {
      icon = Icon(
        selected ? tab.active : tab.icon,
        size: 24,
        color: selected ? AppColors.grey900 : AppColors.grey500,
      );
    }

    return Semantics(
      selected: selected,
      button: true,
      label: tab.label,
      excludeSemantics: true,
      // 물결 효과는 두지 않는다. 먼지가 움직이는 것으로 충분하고, 물결이 겹치면 지저분하다.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 6,
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: Center(
                child: AnimatedScale(
                  duration: const Duration(milliseconds: 200),
                  scale: selected ? 1.08 : 1,
                  child: icon,
                ),
              ),
            ),
            Text(
              tab.label,
              style: AppText.tab.copyWith(
                color: selected ? AppColors.grey900 : AppColors.grey500,
                fontWeight: selected ? FontWeight.w700 : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 가운데 올리기 버튼. 바 위로 조금 튀어나온 진한 보라 먼지.
class _AddButton extends StatelessWidget {
  const _AddButton();

  static const _size = 58.0;

  /// 바 위로 올린 거리. [_AddButtonHitArea]가 이만큼 위까지 누름을 받는다.
  static const lift = 14.0;

  Future<void> _open(BuildContext context) async {
    final route = await showAppSheet<String>(
      context,
      title: '무엇을 올릴까요?',
      builder: (context) => const _AddSheet(),
    );
    if (route != null && context.mounted) {
      context.push(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '올리기',
      excludeSemantics: true,
      child: Center(
        child: Transform.translate(
          offset: const Offset(0, -lift),
          child: GestureDetector(
            onTap: () => _open(context),
            child: const SizedBox.square(
              dimension: _size,
              child: CustomPaint(
                painter: DustBlobPainter(
                  AppColors.primary,
                  ring: AppColors.white,
                ),
                child: Icon(
                  Icons.add_rounded,
                  color: AppColors.white,
                  size: 30,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 올리기 시트: 자주 하는 일 네 가지를 전체 탭 격자와 같은 칸 모양으로.
/// 고른 칸의 경로를 돌려주고, 시트를 닫은 뒤 [_AddButton]이 그 화면을 연다.
class _AddSheet extends StatelessWidget {
  const _AddSheet();

  static const _items = [
    (FlatIconAsset.status, '내 상태', Routes.statusPicker),
    (FlatIconAsset.album, '사진', Routes.photoUpload),
    (FlatIconAsset.calendar, '일정', Routes.eventAdd),
    (FlatIconAsset.memo, '메모', Routes.memoNew),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSizes.formPadding,
          4,
          AppSizes.formPadding,
          16,
        ),
        child: Row(
          spacing: 8,
          children: [
            for (final (icon, label, route) in _items)
              Expanded(
                child: Material(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(18),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => Navigator.of(context).pop(route),
                    child: SizedBox(
                      height: 84,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 8,
                        children: [
                          FlatIcon(icon),
                          Text(label, style: AppText.label),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 먼지 캐릭터 외곽처럼 가장자리가 몽글몽글한 타원. 둘레에 낮고 넓은 물결 9개를 얹는다
/// (작은 크기에서 톱니처럼 보이지 않게).
/// SVG 대신 직접 그리는 이유: 색과 크기를 애니메이션으로 바꾸기 쉽고, 에셋이 하나 줄어든다.
/// [ring]을 주면 바깥에 그 색 테두리를 둘러 바 위로 튀어나온 부분이 바와 떨어져 보이게 한다.
///
/// 쓰는 곳: 하단 탭의 고른 탭 표시, 가운데 올리기 버튼.
class DustBlobPainter extends CustomPainter {
  const DustBlobPainter(this.color, {this.ring});

  final Color color;
  final Color? ring;

  static const _bumps = 9;
  static const _depth = 0.045;

  Path _blob(Size size, double inset) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final rx = (size.width / 2 - inset) / (1 + _depth);
    final ry = (size.height / 2 - inset) / (1 + _depth);
    final path = Path();
    const steps = 140;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps * 2 * math.pi;
      final r = 1 + _depth * math.sin(_bumps * t);
      final x = cx + rx * r * math.cos(t);
      final y = cy + ry * r * math.sin(t);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final ringColor = ring;
    if (ringColor != null) {
      canvas.drawPath(_blob(size, 0), Paint()..color = ringColor);
      canvas.drawPath(_blob(size, 4), Paint()..color = color);
      return;
    }
    canvas.drawPath(_blob(size, 0), Paint()..color = color);
  }

  @override
  bool shouldRepaint(DustBlobPainter old) =>
      old.color != color || old.ring != ring;
}
