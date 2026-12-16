import 'dart:io';
import 'dart:typed_data';

import 'package:gal/gal.dart';

/// 휴대폰 사진첩의 "오손도손" 앨범에 넣는다.
const galleryAlbum = '오손도손';

/// 사진 한 장을 사진첩에 저장한다. 서버 주소면 내려받고, 기기 파일이면 그대로 넣는다.
/// 권한을 거절하면 false를 돌려준다.
Future<bool> savePhotoToGallery({String? url, String? localPath}) async {
  if (!await Gal.hasAccess(toAlbum: true)) {
    final granted = await Gal.requestAccess(toAlbum: true);
    if (!granted) {
      return false;
    }
  }
  if (localPath != null) {
    await Gal.putImage(localPath, album: galleryAlbum);
    return true;
  }
  if (url == null) {
    return false;
  }
  final bytes = await downloadBytes(url);
  await Gal.putImageBytes(bytes, album: galleryAlbum);
  return true;
}

/// presigned 주소에서 파일을 받는다. 인증 헤더를 붙이지 않는다(주소에 서명이 들어 있다).
/// 시간 제한: 연결 15초, 그 뒤 데이터가 30초 동안 한 조각도 안 오면 실패로 본다(전체 시간은 재지 않는다. 큰 원본을 느린 데이터로 받을 수 있게).
/// 예전에는 제한이 없어서 연결이 끊기면 내려받기가 그 장에서 영영 멈췄다.
Future<Uint8List> downloadBytes(String url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final request = await client.getUrl(Uri.parse(url));
    final response = await request.close().timeout(const Duration(seconds: 30));
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException(
        'download failed: ${response.statusCode}',
        uri: Uri.parse(url),
      );
    }
    final builder = BytesBuilder(copy: false);
    await for (final chunk in response.timeout(const Duration(seconds: 30))) {
      builder.add(chunk);
    }
    return builder.takeBytes();
  } finally {
    client.close();
  }
}
