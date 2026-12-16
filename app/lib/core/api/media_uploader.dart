import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_failure.dart';
import '../device/photo_meta.dart';
import 'api_client.dart';
import 'session.dart';

/// 폰 사진 파일을 사진 저장소(Cloudflare R2)에 올리고 mediaId를 돌려준다.
///
/// 순서(서버 MediaController와 deploy/README 8절):
/// 1. POST /families/{id}/media/uploads로 크기와 형식을 알리면, 서버가 10분짜리 presigned PUT 주소를 준다.
/// 2. 그 주소로 파일을 바로 PUT한다. 우리 서버를 거치지 않아 e2-micro 서버의 메모리와 대역폭을 아낀다.
/// 3. 돌려받은 mediaId를 사진 올리기(POST /photos)나 버킷 해냈어요(photoMediaIds)에 싣는다.
///    서버는 그때 파일이 정말 올라왔는지 확인하고, 1시간 안에 어디에도 안 붙은 파일은 정리 스케줄러가 지운다.
///
/// 작은 사진(thumb): 올리기 전에 앱이 짧은 변 480px JPEG을 만들어([PhotoInspector.thumbnail]) 크기를 같이 알리면,
/// 서버가 작은 사진용 주소(thumbUploadUrl)도 준다. 앨범 격자와 폴더 표지는 이 작은 사진을 받아 데이터와 메모리를 아낀다.
/// 작은 사진은 만들거나 올리다 실패해도 넘어간다. 서버가 붙일 때 없으면 원본만 쓴다(MediaService.attach).
///
/// 쓰는 곳: ApiAlbumRepository.upload, ApiBucketRepository.complete, ApiAnniversaryRepository(위시 사진).
class MediaUploader {
  MediaUploader(
    this._api,
    this._familyId, [
    Dio? storageDio,
    this._inspector = const DevicePhotoInspector(),
  ]) : _storageDio = storageDio ?? Dio(_storageOptions);

  /// 저장소 요청의 시간 제한. 엘리베이터나 지하철에서 연결이 끊기면 "올리는 중"이 끝없이 돌지 않게 한다.
  /// send와 receive는 전체 시간이 아니라 "데이터가 오가지 않은 시간"이다(dio가 스트림 사이 간격으로 잰다).
  /// 그래서 느린 데이터로 20MB를 몇 분에 걸쳐 올려도 끊기지 않고, 30초 동안 한 바이트도 안 나가면 실패로 본다.
  static final _storageOptions = BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    sendTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
  );

  /// 이미 저장소에 올린 파일. 키는 [_fileKey](경로, 크기, 고친 시각).
  /// 30장 중 17번째에서 실패한 뒤 "다시 시도"를 누르면 앞의 16장은 다시 올리지 않고 이 값을 쓴다.
  /// 서버는 붙이지 않은 파일을 하루 동안 남겨 두므로(PendingMediaCleanupJob) 그 안의 재시도는 같은 mediaId를 쓸 수 있다.
  /// 사진을 만든 뒤에는 [forget]으로 비운다. 같은 파일을 다음에 또 올리면 새 파일로 올라가야 하기 때문이다.
  final Map<String, UploadedPhoto> _done = {};

  final ApiClient _api;
  final String _familyId;

  /// 저장소용 dio. 우리 서버 주소와 토큰을 붙이면 안 되므로(presigned 서명이 깨진다) 따로 둔다.
  final Dio _storageDio;

  /// 찍은 때와 작은 사진을 뽑는 곳. 테스트는 가짜를 넣는다.
  final PhotoInspector _inspector;

  static const _types = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'heic': 'image/heic',
    'heif': 'image/heif',
    'webp': 'image/webp',
  };

  /// 파일 하나를 올린다. 돌려주는 값: 서버 mediaId.
  /// 지원하지 않는 형식이면 서버에 묻기 전에 [ValidationFailure]를 던진다.
  Future<String> upload(String path) async {
    final file = File(path);
    final extension = path.split('.').last.toLowerCase();
    final contentType = _types[extension];
    if (contentType == null) {
      throw const ValidationFailure('JPEG, PNG, HEIC, WebP 사진만 올릴 수 있어요');
    }
    final size = await file.length();
    final thumb = await _inspector.thumbnail(path);

    final plan = await _api.post(
      '/api/v1/families/${requireFamily(_familyId)}/media/uploads',
      body: {
        'contentType': contentType,
        'sizeBytes': size,
        if (thumb != null) 'thumbSizeBytes': thumb.length,
      },
    ) as Json;

    final headers = (plan['headers'] as Map? ?? const {}).map(
      (key, value) => MapEntry(key as String, value as String),
    );
    try {
      await _storageDio.request<void>(
        plan['uploadUrl'] as String,
        data: file.openRead(),
        options: Options(
          method: plan['method'] as String? ?? 'PUT',
          // 서버가 서명에 넣은 Content-Type을 그대로 보내고 길이를 붙인다. 둘 중 하나라도 다르면 R2가 403을 준다.
          headers: {...headers, Headers.contentLengthHeader: size},
        ),
      );
    } on DioException catch (error) {
      // 저장소 응답은 ProblemDetail이 아니다. 응답이 있으면(서명 만료 등) 서버 문제로, 없으면 인터넷 문제로 본다.
      throw error.response == null
          ? const NetworkFailure()
          : const ServerFailure();
    }
    final thumbUrl = plan['thumbUploadUrl'] as String?;
    if (thumb != null && thumbUrl != null) {
      await _putThumb(thumbUrl, plan, thumb);
    }
    return plan['mediaId'] as String;
  }

  /// 작은 사진 올리기. 실패해도 던지지 않는다(원본은 이미 올라갔고, 서버가 작은 사진 없이 붙인다).
  Future<void> _putThumb(String url, Json plan, Uint8List bytes) async {
    final headers = (plan['thumbHeaders'] as Map? ?? const {}).map(
      (key, value) => MapEntry(key as String, value as String),
    );
    try {
      await _storageDio.request<void>(
        url,
        data: Stream.value(bytes),
        options: Options(
          method: plan['method'] as String? ?? 'PUT',
          headers: {...headers, Headers.contentLengthHeader: bytes.length},
        ),
      );
    } on DioException catch (error) {
      debugPrint('작은 사진 올리기 실패: ${error.type} ${error.response?.statusCode}');
    }
  }

  /// 앨범 사진 올리기용. 파일마다 mediaId와 찍은 때를 같이 돌려준다.
  /// 쓰는 곳: ApiAlbumRepository.upload(POST /photos의 takenAt). 버킷과 위시 사진은 찍은 때를 쓰지 않아 [uploadAll]을 쓴다.
  /// [onProgress]는 한 장 끝날 때마다 (끝난 장 수, 전체)로 불린다. 화면이 "12/30"을 보여 준다.
  /// 차례로 올리는 이유는 [uploadAll]과 같다. 이미 올린 파일([_done])은 건너뛴다.
  Future<List<UploadedPhoto>> uploadPhotos(
    List<String> paths, {
    void Function(int done, int total)? onProgress,
  }) async {
    final photos = <UploadedPhoto>[];
    onProgress?.call(0, paths.length);
    for (final path in paths) {
      final key = await _fileKey(path);
      final done = _done[key];
      if (done != null) {
        photos.add(done);
      } else {
        final takenAt = await _inspector.takenAt(path);
        final photo = UploadedPhoto(
          mediaId: await upload(path),
          takenAt: takenAt,
        );
        _done[key] = photo;
        photos.add(photo);
      }
      onProgress?.call(photos.length, paths.length);
    }
    return photos;
  }

  /// 사진으로 만든 파일을 재시도 기억에서 지운다. ApiAlbumRepository.upload가 POST /photos 성공 뒤 부른다.
  Future<void> forget(List<String> paths) async {
    for (final path in paths) {
      _done.remove(await _fileKey(path));
    }
  }

  /// 같은 파일인지 가리는 키. 경로만 쓰지 않는 이유: image_picker는 임시 폴더에 복사본을 만들고 이름을 다시 쓸 수 있다.
  static Future<String> _fileKey(String path) async {
    final stat = await File(path).stat();
    return '$path|${stat.size}|${stat.modified.millisecondsSinceEpoch}';
  }

  /// 여러 장을 차례로 올린다. 한꺼번에 올리지 않는 이유: 부모님 폰은 데이터가 느린 경우가 많아 동시에 올리면 모두 시간 초과가 나기 쉽다.
  Future<List<String>> uploadAll(List<String> paths) async {
    final ids = <String>[];
    for (final path in paths) {
      ids.add(await upload(path));
    }
    return ids;
  }
}

/// 올린 사진 하나. [takenAt]은 EXIF에서 읽은 찍은 때(UTC), 없으면 null.
class UploadedPhoto {
  const UploadedPhoto({required this.mediaId, this.takenAt});

  final String mediaId;
  final DateTime? takenAt;
}

/// 가족이 바뀌면 새로 만든다.
final mediaUploaderProvider = Provider<MediaUploader>(
  (ref) => MediaUploader(ref.watch(apiClientProvider), watchFamilyId(ref)),
);
