import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../model/mascot_color.dart';
import '../theme/app_sizes.dart';

/// 먼지 캐릭터의 포즈. 디자인 캔버스 "캐릭터 설정과 빈 화면" 보드의 포즈와 쓰는 곳을 그대로 따른다.
/// 몸은 동그랗고 털 뭉치의 크기와 간격이 고르지 않다(털 시안 A안). 손발, 입, 볼터치는 없고 표정은 눈으로만 낸다.
/// 화면 하나에 포즈는 하나만 둔다(디자인 규칙).
enum MascotPose {
  /// 눈만 있는 얼굴. 가족 아바타(사람마다 색 하나)에 쓴다.
  avatar,

  /// 기본(반가워요): 홈, 빈 화면.
  basic,

  /// 신나요(웃는 눈): 잘 지내요, 초대 수락, 처음 들어올 때. 손이 없어서 그림은 basic과 같다.
  wave,

  /// 하트: 보냈어요, 답장 받음.
  heart,

  /// 기다리는 중: 오늘의 한 명 고르는 중, 답 기다림.
  waiting,

  /// 축하: 결과 열림, 목표 달성.
  celebrate,

  /// 걷기: 함께 걷기.
  walk,

  /// 쉬는 중: 조용한 시간, 알림 없음.
  rest,
}

/// 먼지 캐릭터. 포즈마다 SVG 한 장(assets/mascot/<포즈>.svg)이 있고, 몸 채움색(#7ED9BE)만 구성원 색으로 바꿔 그린다.
/// 그래서 DB에는 색 이름(CORAL 등)만 두고, 그림은 앱이 갖는다.
class Mascot extends StatelessWidget {
  const Mascot({
    super.key,
    required this.color,
    this.pose = MascotPose.avatar,
    this.size = AppSizes.mascotSm,
    this.semanticLabel,
  });

  final MascotColor color;
  final MascotPose pose;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return SvgPicture(
      SvgAssetLoader(
        'assets/mascot/${pose.name}.svg',
        colorMapper: _BodyColorMapper(color.body),
      ),
      width: size,
      height: size,
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}

class _BodyColorMapper extends ColorMapper {
  const _BodyColorMapper(this.body);

  static const _source = Color(0xFF7ED9BE);

  final Color body;

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) {
    if (color.toARGB32() == _source.toARGB32()) {
      return body;
    }
    return color;
  }

  @override
  bool operator ==(Object other) =>
      other is _BodyColorMapper && other.body == body;

  @override
  int get hashCode => body.hashCode;
}
