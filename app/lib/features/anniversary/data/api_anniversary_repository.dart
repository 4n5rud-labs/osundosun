import '../../../core/api/api_client.dart';
import '../../../core/api/json_read.dart';
import '../../../core/api/media_uploader.dart';
import '../../../core/api/session.dart';
import 'anniversary_models.dart';
import 'anniversary_repository.dart';

/// [AnniversaryRepository]의 서버 구현. 서버는 AnniversaryController(/anniversaries)와 WishController(/wishes)로 나뉜다.
class ApiAnniversaryRepository implements AnniversaryRepository {
  ApiAnniversaryRepository(this._api, this._uploader, this._familyId);

  final ApiClient _api;
  final MediaUploader _uploader;
  final String _familyId;

  String get _family => '/api/v1/families/${requireFamily(_familyId)}';
  String get _anniversaries => '$_family/anniversaries';
  String get _wishes => '$_family/wishes';

  /// 다가오는 날(nextDate) 순서로 줄 세운다. 음력 기념일은 서버가 올해 양력으로 바꾼 날을 준다.
  @override
  Future<List<Anniversary>> upcoming() async {
    final body = await _api.getJson(_anniversaries);
    final items =
        JsonRead.list(body['anniversaries']).map(_anniversary).toList()
          ..sort((a, b) => a.nextDate.compareTo(b.nextDate));
    return items;
  }

  @override
  Future<Anniversary> add(AnniversaryDraft draft) async => _anniversary(
    await _api.post(_anniversaries, body: _anniversaryBody(draft)) as Json,
  );

  @override
  Future<Anniversary> anniversary(String id) async =>
      _anniversary(await _api.getJson('$_anniversaries/$id'));

  @override
  Future<Anniversary> update(String id, AnniversaryDraft draft) async =>
      _anniversary(
        await _api.put('$_anniversaries/$id', body: _anniversaryBody(draft))
            as Json,
      );

  @override
  Future<void> delete(String id) => _api.delete('$_anniversaries/$id');

  @override
  Future<AnniversarySettings> settings() async =>
      _settings(await _api.getJson('$_anniversaries/settings'));

  /// 서버는 일주일 전 알림만 받는다. 생일 음력 기본값(autoLunar)은 서버가 정한 값이라 보내지 않는다.
  @override
  Future<AnniversarySettings> saveSettings(AnniversarySettings value) async =>
      _settings(
        await _api.put(
          '$_anniversaries/settings',
          body: {'remindWeekBefore': value.remindWeekBefore},
        ) as Json,
      );

  @override
  Future<Map<String, int>> wishCounts() async {
    final body = await _api.getJson('$_wishes/counts');
    return {
      for (final item in JsonRead.list(body['members']))
        item['userId'] as String: (item['count'] as num).toInt(),
    };
  }

  @override
  Future<List<Wish>> wishesOf(String memberId) async {
    final body = await _api.getJson(_wishes, query: {'ownerId': memberId});
    return JsonRead.list(body['wishes']).map(_wish).toList();
  }

  @override
  Future<Wish> wish(String id) async =>
      _wish(await _api.getJson('$_wishes/$id'));

  @override
  Future<Wish> addWish(WishDraft draft) async => _wish(
    await _api.post(_wishes, body: await _wishBody(draft, null)) as Json,
  );

  /// 사진을 안 바꿨으면 화면은 지금 사진 주소(http...)를 그대로 넘긴다. 그때는 지금 사진의 mediaId를 다시 보낸다.
  @override
  Future<Wish> updateWish(String id, WishDraft draft) async {
    final current = await _api.getJson('$_wishes/$id');
    return _wish(
      await _api.put(
        '$_wishes/$id',
        body: await _wishBody(draft, current['photoMediaId'] as String?),
      ) as Json,
    );
  }

  @override
  Future<void> deleteWish(String id) => _api.delete('$_wishes/$id');

  static Json _anniversaryBody(AnniversaryDraft draft) => {
    'title': draft.title,
    'kind': JsonWrite.enumName(draft.kind),
    'memberIds': draft.memberIds,
    'month': draft.month,
    'day': draft.day,
    'lunar': draft.lunar,
    'startYear': draft.startYear,
  };

  /// 사진 경로가 폰 파일이면 먼저 올리고, 주소(http)면 [currentMediaId]를 쓰고, 없으면 사진을 뺀다.
  Future<Json> _wishBody(WishDraft draft, String? currentMediaId) async {
    final path = draft.photoPath;
    final String? mediaId;
    if (path == null) {
      mediaId = null;
    } else if (path.startsWith('http')) {
      mediaId = currentMediaId;
    } else {
      mediaId = await _uploader.upload(path);
    }
    return {
      'title': draft.title,
      'price': draft.price,
      'link': draft.link,
      'note': draft.note,
      'photoMediaId': mediaId,
    };
  }

  static Anniversary _anniversary(Json body) => Anniversary(
    id: body['id'] as String,
    title: body['title'] as String,
    kind: JsonRead.enumOf(AnniversaryKind.values, body['kind']),
    memberIds: JsonRead.strings(body['memberIds']),
    month: body['month'] as int,
    day: body['day'] as int,
    nextDate: JsonRead.date(body['nextDate']),
    lunar: body['lunar'] as bool,
    startYear: body['startYear'] as int?,
    wishOwnerId: body['wishOwnerId'] as String?,
  );

  static AnniversarySettings _settings(Json body) => AnniversarySettings(
    remindWeekBefore: body['remindWeekBefore'] as bool,
    autoLunar: body['autoLunar'] as bool,
  );

  /// 사진 주소는 photoPath에 넣는다. 화면(wishImage)이 http로 시작하면 내려받기 주소로 그린다.
  static Wish _wish(Json body) => Wish(
    id: body['id'] as String,
    ownerId: body['ownerId'] as String,
    title: body['title'] as String,
    createdAt: JsonRead.instant(body['createdAt']),
    price: body['price'] as int?,
    link: body['link'] as String?,
    note: body['note'] as String?,
    photoPath: body['photoUrl'] as String?,
  );
}
