import 'package:flutter/foundation.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/json_read.dart';
import '../../../core/api/media_uploader.dart';
import '../../../core/api/session.dart';
import '../../../core/data/app_failure.dart';
import '../../../core/util/date_format.dart';
import 'album_models.dart';
import 'album_repository.dart';

/// [AlbumRepository]의 서버 구현. 서버 AlbumController(/families/{familyId}/album, /photos, /album/folders)와 같다.
///
/// 앨범 첫 화면(GET .../album)은 장 수, 오늘의 한 장, 폴더, 1년 전 오늘, 연도를 한 번에 준다.
/// 인터페이스는 이것을 메서드 여러 개로 나눠 묻기 때문에, 첫 화면이 그릴 때 같은 요청이 여러 번 나가지 않게 몇 초 동안 응답을 같이 쓴다.
class ApiAlbumRepository implements AlbumRepository {
  ApiAlbumRepository(this._api, this._uploader, this._familyId);

  final ApiClient _api;
  final MediaUploader _uploader;
  final String _familyId;

  /// 같은 요약을 같이 쓰는 시간. 사진을 올리거나 고른 뒤에는 바로 비운다.
  static const _summaryTtl = Duration(seconds: 5);
  Future<Json>? _summary;
  DateTime _summaryAt = DateTime.fromMillisecondsSinceEpoch(0);

  String get _family => '/api/v1/families/${requireFamily(_familyId)}';

  Future<Json> _album() {
    final now = DateTime.now();
    final cached = _summary;
    if (cached != null && now.difference(_summaryAt) < _summaryTtl) {
      return cached;
    }
    _summaryAt = now;
    final future = _api.getJson('$_family/album');
    _summary = future;
    // 실패한 응답을 5초 동안 붙잡아 두지 않게, 실패하면 비운다. 실패 자체는 부른 쪽이 받는다.
    future.then<void>(
      (_) {},
      onError: (Object _) {
        if (identical(_summary, future)) {
          _summary = null;
        }
      },
    );
    return future;
  }

  void _forgetSummary() => _summary = null;

  @override
  Future<int> totalCount() async =>
      ((await _album())['totalCount'] as num).toInt();

  @override
  Future<List<TodayPick>> todayPicks() async =>
      JsonRead.list((await _album())['todayPicks']).map(_pick).toList();

  @override
  Future<List<DailyDay>> dailyMonth(DateTime month) async {
    final key = '${month.year}-${month.month.toString().padLeft(2, '0')}';
    final body = await _api.getJson(
      '$_family/album/daily',
      query: {'month': key},
    );
    return JsonRead.list(body['days'])
        .map(
          (day) => DailyDay(
            date: JsonRead.date(day['day']),
            picks: JsonRead.list(day['picks']).map(_pick).toList(),
          ),
        )
        .toList();
  }

  @override
  Future<List<Folder>> folders() async {
    final body = await _api.getJson('$_family/album/folders');
    return JsonRead.list(body['folders']).map(_folder).toList();
  }

  /// 한 쪽만 받는다. 묶기와 이어 받기는 ByDateController가 한다.
  /// 예전에는 열 때마다 200장씩 5쪽(1,000장)까지 차례로 받아서, 느리고 1,000장 넘는 날은 말없이 잘렸다.
  @override
  Future<PhotoPage> photoPage({String? cursor, int pageSize = 120}) async {
    final body = await _api.getJson(
      '$_family/photos',
      query: {'size': pageSize, 'cursor': ?cursor},
    );
    return PhotoPage(
      photos: JsonRead.list(body['photos']).map(_photo).toList(),
      nextCursor: body['nextCursor'] as String?,
    );
  }

  /// 서버 연도 목록에는 표지가 없다. 해마다 최신 세 장을 따로 받는다.
  /// 가족 앨범은 해가 몇 개뿐이라 요청 몇 번이면 되고, 서버 응답을 키우지 않으려고 이렇게 했다.
  @override
  Future<List<YearSummary>> byYear() async {
    final years = JsonRead.list((await _album())['years']);
    return Future.wait(
      years.map((year) async {
        final covers = await _api.getJson(
          '$_family/photos',
          query: {'year': year['year'], 'size': 3},
        );
        return YearSummary(
          year: year['year'] as int,
          count: (year['count'] as num).toInt(),
          covers: JsonRead.list(covers['photos']).map(_photo).toList(),
        );
      }),
    );
  }

  @override
  Future<Memory?> memory() async {
    final memory = (await _album())['oneYearAgo'] as Json?;
    if (memory == null) {
      return null;
    }
    final photos = JsonRead.list(memory['photos']).map(_thumb).toList();
    if (photos.isEmpty) {
      return null;
    }
    return Memory(date: JsonRead.date(memory['date']), photos: photos);
  }

  /// 서버에 폴더 하나만 받는 API가 없어 목록에서 찾는다. 없으면 지워진 폴더다.
  @override
  Future<Folder> folder(String id) async {
    final all = await folders();
    return all.firstWhere(
      (folder) => folder.id == id,
      orElse: () => throw const GoneFailure(),
    );
  }

  @override
  Future<List<Photo>> photosInFolder(String folderId) async {
    final body = await _api.getJson(
      '$_family/photos',
      query: {'folderId': folderId, 'size': 200},
    );
    return JsonRead.list(body['photos']).map(_photo).toList();
  }

  @override
  Future<List<Photo>> recentPhotos() async {
    final body = await _api.getJson('$_family/photos');
    return JsonRead.list(body['photos']).map(_photo).toList();
  }

  @override
  Future<Photo> photo(String id) async =>
      _detailPhoto(await _api.getJson('$_family/photos/$id'));

  @override
  Future<List<PhotoComment>> comments(String photoId) async {
    final body = await _api.getJson('$_family/photos/$photoId');
    final now = DateTime.now();
    return JsonRead.list(body['comments'])
        .map(
          (comment) => PhotoComment(
            id: comment['id'] as String,
            authorId: comment['authorId'] as String,
            text: comment['body'] as String,
            timeLabel: KDate.ago(JsonRead.instant(comment['createdAt']), now),
          ),
        )
        .toList();
  }

  @override
  Future<void> addComment(String photoId, String text) =>
      _api.post('$_family/photos/$photoId/comments', body: {'body': text});

  /// 화면이 들고 있던 값 대신 서버의 지금 상태(hearted)를 보고 뒤집는다.
  @override
  Future<Photo> toggleHeart(String photoId) async {
    final current = await _api.getJson('$_family/photos/$photoId');
    final hearted = (current['photo'] as Json)['hearted'] == true;
    final path = '$_family/photos/$photoId/heart';
    final body = hearted ? await _api.delete(path) : await _api.put(path);
    return _detailPhoto(body as Json);
  }

  @override
  Future<void> moveToFolder(List<String> photoIds, String folderId) =>
      _move(photoIds, folderId);

  @override
  Future<Folder> createFolder(String name, List<String> photoIds) async {
    final created = _folder(
      await _api.post('$_family/album/folders', body: {'name': name}) as Json,
    );
    if (photoIds.isEmpty) {
      return created;
    }
    await _move(photoIds, created.id);
    // 옮긴 뒤의 장 수와 표지를 다시 받는다.
    return folder(created.id);
  }

  @override
  Future<Folder> renameFolder(String folderId, String name) async => _folder(
    await _api.put('$_family/album/folders/$folderId', body: {'name': name})
        as Json,
  );

  @override
  Future<void> deleteFolder(String folderId) =>
      _api.delete('$_family/album/folders/$folderId');

  @override
  Future<void> removeFromFolder(List<String> photoIds) => _move(photoIds, null);

  Future<void> _move(List<String> photoIds, String? folderId) async {
    await _api.put(
      '$_family/photos/folder',
      body: {'photoIds': photoIds, 'folderId': folderId},
    );
    _forgetSummary();
  }

  @override
  Future<Photo> updatePhoto(
    String photoId, {
    String? caption,
    String? place,
  }) async {
    final body = await _api.put(
      '$_family/photos/$photoId',
      body: {'caption': caption, 'place': place},
    );
    return _detailPhoto(body as Json);
  }

  @override
  Future<void> deletePhoto(String photoId) async {
    await _api.delete('$_family/photos/$photoId');
    _forgetSummary();
  }

  @override
  Future<void> deleteComment(String photoId, String commentId) =>
      _api.delete('$_family/photos/$photoId/comments/$commentId');

  /// 파일을 저장소에 하나씩 올린 뒤 한 번에 사진으로 만든다. [UploadDraft.asTodayPick]이면 첫 장을 오늘의 한 장으로 고른다.
  /// 찍은 때(takenAt)는 EXIF에서 읽어 보낸다. 없으면 비워 보내고 서버가 올린 때로 채운다.
  /// image_picker가 넘기는 파일은 복사본이라 파일 시각은 찍은 때가 아니다. 그래서 EXIF를 읽는다(DevicePhotoInspector).
  ///
  /// 실패와 재시도: 저장소 올리기 중 한 장이 실패하면 사진을 만들지 않고 던진다. 이미 올린 장은 [MediaUploader]가 기억해서,
  /// 다시 부르면 실패한 장부터 이어 올린다. 사진을 만든 뒤에는 그 기억을 비운다.
  /// 오늘의 한 장 고르기는 사진이 만들어진 뒤의 일이라, 실패해도 던지지 않고 [UploadResult.todayPickFailed]로 알린다.
  @override
  Future<UploadResult> upload(
    UploadDraft draft, {
    void Function(int done, int total)? onProgress,
  }) async {
    if (draft.filePaths.length > maxUploadPhotos) {
      throw const ValidationFailure('한 번에 $maxUploadPhotos장까지 올릴 수 있어요');
    }
    final uploaded = await _uploader.uploadPhotos(
      draft.filePaths,
      onProgress: onProgress,
    );
    final body = await _api.post(
      '$_family/photos',
      body: {
        'photos': [
          for (final photo in uploaded)
            {
              'mediaId': photo.mediaId,
              if (photo.takenAt != null)
                'takenAt': JsonWrite.instant(photo.takenAt!),
              'caption': draft.caption,
            },
        ],
        'folderId': draft.folderId,
      },
    ) as List;
    await _uploader.forget(draft.filePaths);
    _forgetSummary();
    final photos = body.cast<Json>().map(_photo).toList();
    var todayPickFailed = false;
    if (draft.asTodayPick && photos.isNotEmpty) {
      try {
        await _api.put(
          '$_family/album/today',
          body: {'photoId': photos.first.id},
        );
      } on AppFailure catch (error) {
        debugPrint('오늘의 한 장 고르기 실패: $error');
        todayPickFailed = true;
      }
    }
    return UploadResult(photos: photos, todayPickFailed: todayPickFailed);
  }

  /// 색 칸(사진을 받기 전 자리)의 색을 사진마다 다르게 하려고 id로 고른다.
  static int _seed(String id) => id.hashCode & 0x7fffffff;

  static Photo _photo(Json body) {
    final id = body['id'] as String;
    return Photo(
      id: id,
      uploaderId: body['uploaderId'] as String,
      takenAt: JsonRead.instant(body['takenAt']),
      colorSeed: _seed(id),
      folderId: body['folderId'] as String?,
      place: body['place'] as String?,
      caption: body['caption'] as String?,
      hearts: (body['heartCount'] as num? ?? 0).toInt(),
      heartedByMe: body['hearted'] as bool? ?? false,
      commentCount: (body['commentCount'] as num? ?? 0).toInt(),
      url: body['url'] as String?,
      thumbUrl: body['thumbUrl'] as String?,
    );
  }

  /// 사진 상세(PhotoDetailResponse)는 사진을 photo 안에 담아 준다.
  static Photo _detailPhoto(Json body) => _photo(body['photo'] as Json);

  /// 오늘의 한 장과 1년 전 오늘은 작은 사진(PhotoThumb)만 온다. 누가 올렸는지는 화면에서 쓰지 않는다.
  static Photo _thumb(Json body) {
    final id = body['id'] as String;
    return Photo(
      id: id,
      uploaderId: '',
      takenAt: JsonRead.instant(body['takenAt']),
      colorSeed: _seed(id),
      thumbUrl: body['url'] as String?,
    );
  }

  static TodayPick _pick(Json body) => TodayPick(
    memberId: body['memberId'] as String,
    photo: _thumb(body['photo'] as Json),
  );

  /// 서버는 표지 한 장(coverUrl)만 준다. 화면의 표지 세 칸 중 첫 칸만 채운다.
  static Folder _folder(Json body) {
    final id = body['id'] as String;
    final cover = body['coverUrl'] as String?;
    return Folder(
      id: id,
      name: body['name'] as String,
      photoCount: (body['photoCount'] as num).toInt(),
      covers: [
        if (cover != null)
          Photo(
            id: '$id-cover',
            uploaderId: '',
            takenAt: DateTime.now(),
            colorSeed: _seed(id),
            thumbUrl: cover,
          ),
      ],
      locked: body['kind'] == 'BUCKET',
    );
  }
}
