import 'package:flutter/widgets.dart';

/// 평면 그림 아이콘 (assets/icons/ic_*.png). 크기는 40, 64, 104 중에서 쓴다.
enum FlatIconAsset {
  pick('ic_pick'),
  status('ic_status'),
  bucket('ic_bucket'),
  gift('ic_gift'),
  memo('ic_memo'),
  steps('ic_steps'),
  vote('ic_vote'),
  party('ic_party'),
  album('ic_album'),
  calendar('ic_calendar'),
  bell('ic_bell'),
  house('ic_house'),
  lock('ic_lock');

  const FlatIconAsset(this.file);

  final String file;

  String get path => 'assets/icons/$file.png';
}

class FlatIcon extends StatelessWidget {
  const FlatIcon(this.icon, {super.key, this.size = 40});

  final FlatIconAsset icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      icon.path,
      width: size,
      height: size,
      excludeFromSemantics: true,
      filterQuality: FilterQuality.medium,
    );
  }
}
