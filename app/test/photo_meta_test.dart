import 'package:flutter_test/flutter_test.dart';
import 'package:osondoson/core/device/photo_meta.dart';

void main() {
  final now = DateTime.utc(2026, 11, 6);

  test('시간대가 있으면 그 시간대로 UTC를 만든다', () {
    expect(
      parseExifDate('2026:11:05 14:30:12', '+09:00', now: now),
      DateTime.utc(2026, 11, 5, 5, 30, 12),
    );
    expect(
      parseExifDate('2026:11:05 14:30:12', '-05:00', now: now),
      DateTime.utc(2026, 11, 5, 19, 30, 12),
    );
  });

  test('시간대가 없으면 폰 시간대로 본다', () {
    expect(
      parseExifDate('2026:11:05 14:30:12', null, now: now),
      DateTime(2026, 11, 5, 14, 30, 12).toUtc(),
    );
  });

  test('틀린 시계와 이상한 값은 버린다', () {
    expect(parseExifDate('0000:00:00 00:00:00', null, now: now), isNull);
    expect(parseExifDate('1980:01:01 00:00:00', '+00:00', now: now), isNull);
    expect(parseExifDate('2030:01:01 00:00:00', '+00:00', now: now), isNull);
    expect(parseExifDate('어제', null, now: now), isNull);
  });

  test('없는 날짜와 시각은 다음 날로 넘기지 않고 버린다', () {
    expect(parseExifDate('2026:02:31 10:00:00', '+09:00', now: now), isNull);
    expect(parseExifDate('2026:11:05 25:00:00', '+09:00', now: now), isNull);
    expect(parseExifDate('2026:11:05 14:61:00', null, now: now), isNull);
  });
}
