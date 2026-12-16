import '../../../core/data/fake_latency.dart';
import '../../album/data/album_repository.dart';
import '../../memo/data/memo_repository.dart';
import 'export_repository.dart';

/// 서버 연결 전까지 쓰는 메모리 속 가짜 ExportRepository. 화면 테스트(screens_smoke_test)와 개발 중 화면 확인에 쓴다.
/// 모든 메서드는 fakeLatency로 짧게 기다려 실제 네트워크처럼 불러오는 중 화면이 보이게 한다. 앱을 끄면 바뀐 내용은 사라진다.
/// API 구현이 생기면 export의 *_providers.dart에서 이 클래스 대신 그것을 돌려주고, 이 파일은 테스트용으로 남긴다.
class FakeExportRepository implements ExportRepository {
  FakeExportRepository(this._album, this._memo);

  final AlbumRepository _album;
  final MemoRepository _memo;

  @override
  Future<ExportBundle> bundle() async {
    final photos = await _album.recentPhotos();
    final memos = await _memo.memos();
    return fakeLatency(() {
      final text = memos
          .map(
            (memo) => '[${memo.category.label}] ${memo.title}\n${memo.content}',
          )
          .join('\n\n');
      return ExportBundle(
        familyName: '우리 가족',
        photos: [
          for (final photo in photos)
            ExportPhoto(
              fileName: '${photo.id}.jpg',
              url: photo.url,
              localPath: photo.localPath,
            ),
        ],
        memoText: text,
        memoCount: memos.length,
      );
    });
  }

  @override
  Future<({Map<String, String> urls, DateTime expiresAt})> freshUrls(
    List<String> photoIds,
  ) async => (
    urls: const <String, String>{},
    expiresAt: DateTime.now().add(const Duration(hours: 1)),
  );
}
