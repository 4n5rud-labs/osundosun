import 'package:flutter_test/flutter_test.dart';
import 'package:osondoson/features/family/data/family_models.dart';

void main() {
  const token = 'k3Vq9xTz0bLm2RfWc7YhNa';

  test('카톡 메시지를 통째로 붙여넣어도 토큰을 찾는다', () {
    const message =
        '오손도손에서 우리 가족과 함께해요.\n아래 링크를 누르면 바로 들어올 수 있어요.\n'
        'https://osondoson.togetherbros.uk/i/$token';
    expect(InviteLink.tokenFrom(message), token);
  });

  test('토큰만 붙여넣어도 받는다', () {
    expect(InviteLink.tokenFrom('  $token \n'), token);
  });

  test('잘린 링크나 다른 글은 받지 않는다', () {
    expect(
      InviteLink.tokenFrom('https://osondoson.togetherbros.uk/i/k3Vq9xTz'),
      isNull,
    );
    expect(
      InviteLink.tokenFrom('https://osondoson.togetherbros.uk/i/${token}extra'),
      isNull,
    );
    expect(InviteLink.tokenFrom('482915'), isNull);
  });
}
