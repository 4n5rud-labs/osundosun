import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// 사진 한 칸. 사진이 없으면(목 데이터) 파스텔 색 칸으로, [image]가 있으면 사진으로 그린다.
class PhotoTile extends StatelessWidget {
  const PhotoTile({
    super.key,
    required this.colorSeed,
    this.image,
    this.radius = 4,
    this.onTap,
    this.aspectRatio = 1,
    this.selected,
    this.semanticLabel = '사진',
  });

  final int colorSeed;
  final ImageProvider? image;
  final double radius;
  final VoidCallback? onTap;

  /// null이면 비율을 정하지 않고 부모 크기를 꽉 채운다.
  final double? aspectRatio;

  /// null이면 고르기 모드가 아니다.
  final bool? selected;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final placeholder = AppColors
        .photoPlaceholders[colorSeed % AppColors.photoPlaceholders.length];

    return Semantics(
      image: true,
      label: semanticLabel,
      button: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        child: _ratio(
          ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: placeholder),
                if (image != null) Image(image: image!, fit: BoxFit.cover),
                if (selected != null)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: selected! ? AppColors.primary : Colors.white70,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.white, width: 2),
                      ),
                      child: selected!
                          ? const Icon(
                              Icons.check_rounded,
                              size: 13,
                              color: AppColors.white,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _ratio(Widget child) {
    if (aspectRatio == null) {
      return child;
    }
    return AspectRatio(aspectRatio: aspectRatio!, child: child);
  }
}
