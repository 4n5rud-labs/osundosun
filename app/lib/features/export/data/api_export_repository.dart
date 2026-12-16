import '../../../core/api/api_client.dart';
import '../../../core/api/json_read.dart';
import '../../../core/api/session.dart';
import '../../memo/data/memo_models.dart';
import 'export_repository.dart';

/// [ExportRepository]의 서버 구현. GET /families/{familyId}/export(만든 사람만, 아니면 403).
/// 서버는 파일을 묶지 않고 한 시간짜리 사진 주소와 메모 목록을 준다. 메모 글 파일은 가짜 구현과 같은 모양으로 앱이 만든다.
class ApiExportRepository implements ExportRepository {
  ApiExportRepository(this._api, this._familyId);

  final ApiClient _api;
  final String _familyId;

  @override
  Future<ExportBundle> bundle() async {
    final body = await _api.getJson(
      '/api/v1/families/${requireFamily(_familyId)}/export',
    );
    final memos = JsonRead.list(body['memos']);
    final text = memos
        .map((memo) {
          final category = JsonRead.enumOf(
            MemoCategory.values,
            memo['category'],
          );
          return '[${category.label}] ${memo['title']}\n${memo['content']}';
        })
        .join('\n\n');
    return ExportBundle(
      familyName: body['familyName'] as String,
      photos: JsonRead.list(body['photos'])
          .map(
            (photo) => ExportPhoto(
              id: photo['id'] as String,
              fileName: photo['fileName'] as String,
              url: photo['url'] as String,
            ),
          )
          .toList(),
      memoText: text,
      memoCount: memos.length,
      urlsExpireAt: JsonRead.instant(body['urlsExpireAt']),
    );
  }

  @override
  Future<({Map<String, String> urls, DateTime expiresAt})> freshUrls(
    List<String> photoIds,
  ) async {
    final body = await _api.post(
      '/api/v1/families/${requireFamily(_familyId)}/export/photo-urls',
      body: {'photoIds': photoIds},
    ) as Json;
    return (
      urls: {
        for (final item in JsonRead.list(body['urls']))
          item['photoId'] as String: item['url'] as String,
      },
      expiresAt: JsonRead.instant(body['urlsExpireAt']),
    );
  }
}
