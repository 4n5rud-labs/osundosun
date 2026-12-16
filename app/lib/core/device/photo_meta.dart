import 'dart:io';
import 'dart:ui' as ui;

import 'package:exif/exif.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

/// 올리기 전에 사진 파일에서 뽑는 두 가지: 찍은 때(EXIF)와 목록용 작은 사진(JPEG).
///
/// 왜 앱에서 하나: 서버(e2-micro)는 이미지 라이브러리와 CPU를 쓰지 않기로 했다(MediaService 주석).
/// 그래서 앱이 작은 사진을 만들어 같이 올리고, 찍은 때도 앱이 읽어 POST /photos의 takenAt에 싣는다.
///
/// 둘 다 실패해도 사진 올리기는 막지 않는다. 찍은 때가 없으면 서버가 올린 때로 채우고,
/// 작은 사진이 없으면 서버가 목록에도 원본 주소를 준다.
///
/// 쓰는 곳: MediaUploader(올릴 때). 테스트는 [PhotoInspector]를 가짜로 바꿔 끼운다.
abstract interface class PhotoInspector {
  /// 찍은 때(UTC). 정보가 없거나 이상하면 null.
  Future<DateTime?> takenAt(String path);

  /// 목록용 작은 JPEG. 만들 수 없으면 null.
  Future<Uint8List?> thumbnail(String path);
}

/// 실제 폰에서 쓰는 구현. EXIF는 exif 패키지(파일 앞부분만 읽는다), 작은 사진은 flutter_image_compress(안드로이드 기본 디코더).
class DevicePhotoInspector implements PhotoInspector {
  const DevicePhotoInspector();

  /// 작은 사진의 짧은 변 길이(px). 앨범 격자 한 칸이 폰에서 많아야 400px 남짓이라 이 정도면 흐려 보이지 않는다.
  static const thumbShortSide = 480;

  /// 서버 한도(MediaService.MAX_THUMB_BYTES 1MB)보다 작게. 넘으면 작은 사진 없이 올린다.
  static const _maxThumbBytes = 1024 * 1024;

  @override
  Future<DateTime?> takenAt(String path) async {
    try {
      final tags = await readExifFromFile(File(path), details: false);
      final original = tags['EXIF DateTimeOriginal'] ?? tags['Image DateTime'];
      if (original == null) {
        return null;
      }
      return parseExifDate(
        original.printable,
        tags['EXIF OffsetTimeOriginal']?.printable,
        now: DateTime.now(),
      );
    } catch (error) {
      debugPrint('찍은 때 읽기 실패: $error');
      return null;
    }
  }

  @override
  Future<Uint8List?> thumbnail(String path) async {
    try {
      if (path.toLowerCase().endsWith('.png')) {
        return await _whiteBackedThumb(path);
      }
      // minWidth, minHeight는 "이보다 작아지지 않게"라 짧은 변이 480px이 된다. 회전 정보(EXIF Orientation)는 바로잡아 굽는다.
      final bytes = await FlutterImageCompress.compressWithFile(
        path,
        minWidth: thumbShortSide,
        minHeight: thumbShortSide,
        quality: 78,
      );
      if (bytes == null || bytes.isEmpty || bytes.length > _maxThumbBytes) {
        return null;
      }
      return bytes;
    } catch (error) {
      debugPrint('작은 사진 만들기 실패: $error');
      return null;
    }
  }

  /// PNG용 작은 사진. JPEG에는 투명이 없어서 그대로 바꾸면 투명한 곳이 검게 나온다(스티커, 캡처의 둥근 모서리 등).
  /// 그래서 작게 풀어(targetWidth) 흰 바탕 위에 그린 뒤 JPEG으로 굽는다. 작게 풀고 나서 그리므로 메모리는 작은 사진 크기만 쓴다.
  Future<Uint8List?> _whiteBackedThumb(String path) async {
    final bytes = await File(path).readAsBytes();
    final probe = await ui.ImmutableBuffer.fromUint8List(bytes);
    final descriptor = await ui.ImageDescriptor.encoded(probe);
    final shortSide = descriptor.width < descriptor.height
        ? descriptor.width
        : descriptor.height;
    final scale = shortSide > thumbShortSide ? thumbShortSide / shortSide : 1.0;
    final codec = await descriptor.instantiateCodec(
      targetWidth: (descriptor.width * scale).round(),
      targetHeight: (descriptor.height * scale).round(),
    );
    final image = (await codec.getNextFrame()).image;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final size = ui.Size(image.width.toDouble(), image.height.toDouble());
    canvas.drawRect(
      ui.Offset.zero & size,
      ui.Paint()..color = const ui.Color(0xFFFFFFFF),
    );
    canvas.drawImage(image, ui.Offset.zero, ui.Paint());
    final flat = await recorder.endRecording().toImage(
      image.width,
      image.height,
    );
    final png = await flat.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    flat.dispose();
    codec.dispose();
    descriptor.dispose();
    probe.dispose();
    if (png == null) {
      return null;
    }
    final jpeg = await FlutterImageCompress.compressWithList(
      png.buffer.asUint8List(),
      quality: 78,
      format: CompressFormat.jpeg,
    );
    if (jpeg.isEmpty || jpeg.length > _maxThumbBytes) {
      return null;
    }
    return jpeg;
  }
}

/// EXIF 날짜("2026:11:05 14:30:12")를 UTC로 바꾼다.
///
/// - [offset]("+09:00")이 있으면 그 시간대로 본다. 없으면(오래된 폰, 많은 안드로이드 사진) 이 폰의 시간대로 본다.
///   해외에서 찍고 한국에서 올리면 몇 시간 어긋날 수 있지만, 날짜 묶음(날짜별 보기)에는 거의 영향이 없다.
/// - 1990년 전이나 [now]보다 하루 넘게 뒤면 카메라 시계가 틀린 것으로 보고 버린다(null). 그러면 서버가 올린 때로 채운다.
///
/// 쓰는 곳: [DevicePhotoInspector.takenAt]. 순수 함수라 테스트에서 직접 부른다.
DateTime? parseExifDate(String value, String? offset, {required DateTime now}) {
  final match = RegExp(r'^(\d{4}):(\d{2}):(\d{2}) (\d{2}):(\d{2}):(\d{2})')
      .firstMatch(value.trim());
  if (match == null) {
    return null;
  }
  final parts = [for (var i = 1; i <= 6; i++) int.parse(match.group(i)!)];
  // DateTime은 2월 31일이나 25시를 다음 날로 넘겨 받아 준다. 만든 값을 다시 비교해 넘어간 날짜는 버린다.
  final check = DateTime.utc(
    parts[0],
    parts[1],
    parts[2],
    parts[3],
    parts[4],
    parts[5],
  );
  if (check.month != parts[1] ||
      check.day != parts[2] ||
      check.hour != parts[3] ||
      check.minute != parts[4] ||
      check.second != parts[5]) {
    return null;
  }

  final DateTime utc;
  final zone = RegExp(r'^([+-])(\d{2}):(\d{2})$')
      .firstMatch(offset?.trim() ?? '');
  if (zone != null) {
    final sign = zone.group(1) == '-' ? -1 : 1;
    final shift = Duration(
      hours: int.parse(zone.group(2)!),
      minutes: int.parse(zone.group(3)!),
    );
    final wall = DateTime.utc(
      parts[0],
      parts[1],
      parts[2],
      parts[3],
      parts[4],
      parts[5],
    );
    utc = sign > 0 ? wall.subtract(shift) : wall.add(shift);
  } else {
    utc = DateTime(
      parts[0],
      parts[1],
      parts[2],
      parts[3],
      parts[4],
      parts[5],
    ).toUtc();
  }

  if (utc.year < 1990 ||
      utc.isAfter(now.toUtc().add(const Duration(days: 1)))) {
    return null;
  }
  return utc;
}
