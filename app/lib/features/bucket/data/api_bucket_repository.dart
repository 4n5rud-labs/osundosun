import '../../../core/api/api_client.dart';
import '../../../core/api/json_read.dart';
import '../../../core/api/media_uploader.dart';
import '../../../core/api/session.dart';
import '../../../core/util/date_format.dart';
import 'bucket_models.dart';
import 'bucket_repository.dart';

/// [BucketRepository]의 서버 구현. 서버 BucketController(/families/{familyId}/buckets)와 같다.
class ApiBucketRepository implements BucketRepository {
  ApiBucketRepository(this._api, this._uploader, this._familyId);

  final ApiClient _api;
  final MediaUploader _uploader;
  final String _familyId;

  String get _path => '/api/v1/families/${requireFamily(_familyId)}/buckets';

  @override
  Future<List<BucketItem>> items() async {
    final body = await _api.getJson(_path);
    return JsonRead.list(body['items']).map(_item).toList();
  }

  @override
  Future<BucketItem> item(String id) async =>
      _item(await _api.getJson('$_path/$id'));

  @override
  Future<BucketItem> add(BucketDraft draft) async =>
      _item(await _api.post(_path, body: _body(draft)) as Json);

  @override
  Future<BucketItem> update(String id, BucketDraft draft) async =>
      _item(await _api.put('$_path/$id', body: _body(draft)) as Json);

  @override
  Future<void> delete(String id) => _api.delete('$_path/$id');

  @override
  Future<BucketItem> addComment(String id, String text) async => _item(
    await _api.post('$_path/$id/comments', body: {'body': text}) as Json,
  );

  /// 서버는 204만 주므로 지운 뒤 다시 불러온다.
  @override
  Future<BucketItem> deleteComment(String id, String commentId) async {
    await _api.delete('$_path/$id/comments/$commentId');
    return item(id);
  }

  /// 지금 상태를 몰라도 되게 서버 응답의 meToo를 먼저 본다. 화면이 들고 있는 값은 오래됐을 수 있어서다.
  @override
  Future<BucketItem> toggleMeToo(String id) async {
    final current = await _api.getJson('$_path/$id');
    final body = current['meToo'] == true
        ? await _api.delete('$_path/$id/me-too')
        : await _api.put('$_path/$id/me-too');
    return _item(body as Json);
  }

  /// 사진을 먼저 저장소에 올리고 mediaId를 싣는다. 서버가 앨범 "버킷리스트" 폴더에 사진을 넣는다.
  @override
  Future<BucketItem> complete(
    String id, {
    required DateTime date,
    String? note,
    List<String> photoPaths = const [],
  }) async {
    final mediaIds = await _uploader.uploadAll(photoPaths);
    final body = await _api.post(
      '$_path/$id/complete',
      body: {
        'doneOn': JsonWrite.date(date),
        'note': note,
        'photoMediaIds': mediaIds,
      },
    );
    return _item(body as Json);
  }

  static Json _body(BucketDraft draft) => {
    'title': draft.title,
    'withIds': draft.withIds,
    'when': JsonWrite.enumName(draft.when),
  };

  static BucketItem _item(Json body) {
    final photos = JsonRead.list(body['donePhotos']);
    return BucketItem(
      id: body['id'] as String,
      title: body['title'] as String,
      proposerId: body['proposerId'] as String,
      proposedAt: JsonRead.instant(body['proposedAt']),
      withIds: JsonRead.strings(body['withIds']),
      when: JsonRead.enumOf(BucketWhen.values, body['when']),
      whenNote: body['whenNote'] as String?,
      meTooIds: JsonRead.strings(body['meTooIds']),
      comments: JsonRead.list(body['comments'])
          .map(
            (comment) => BucketComment(
              id: comment['id'] as String,
              authorId: comment['authorId'] as String,
              text: comment['body'] as String,
            ),
          )
          .toList(),
      // 해낸 날은 날짜(LocalDate)로 오지만 화면은 DateTime을 쓴다. 0시로 읽는다.
      doneAt: body['done'] == true
          ? KDate.dateOnly(JsonRead.date(body['doneOn']))
          : null,
      doneNote: body['doneNote'] as String?,
      donePhotoSeeds: List.generate(photos.length, (index) => index),
      donePhotoUrls: photos.map((photo) => photo['url'] as String).toList(),
    );
  }
}
