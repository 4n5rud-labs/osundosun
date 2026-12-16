import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/session.dart';
import '../../core/api/media_uploader.dart';
import '../../core/widgets/feedback.dart';
import 'data/api_album_repository.dart';

import 'data/album_models.dart';
import 'data/album_repository.dart';
import 'data/fake_album_repository.dart';

/// 앨범 리포지토리 바인딩. 서버 주소가 있으면(useApi) 서버 구현, 없으면 가짜를 돌려준다(Spring의 @Bean 하나를 바꿔 끼우는 것과 같다).
/// 쓰는 곳: export_providers, folder_screens, photo_comments_screen, photo_detail_screen, photo_upload_screen.
final albumRepositoryProvider = Provider<AlbumRepository>(
  (ref) => useApi
      ? ApiAlbumRepository(
          ref.watch(apiClientProvider),
          ref.watch(mediaUploaderProvider),
          watchFamilyId(ref),
        )
      : FakeAlbumRepository(),
);

/// 가족 사진 전체 장 수. 앨범 첫 화면 제목 옆 숫자.
/// 쓰는 곳: album_screen.
final albumCountProvider = FutureProvider<int>(
  (ref) => ref.watch(albumRepositoryProvider).totalCount(),
);

/// 오늘 가족이 고른 오늘의 한 장들(구성원 순서).
/// 쓰는 곳: album_screen, home_screen.
final todayPicksProvider = FutureProvider<List<TodayPick>>(
  (ref) => ref.watch(albumRepositoryProvider).todayPicks(),
);

/// 오늘의 한 장 모음. 키는 그 달 1일.
final dailyMonthProvider = FutureProvider.family<List<DailyDay>, DateTime>(
  (ref, month) => ref.watch(albumRepositoryProvider).dailyMonth(month),
);

/// 폴더 목록(사진 수와 표지 포함). 폴더 고르기 시트도 같은 값을 쓴다.
/// 쓰는 곳: album_screen, folder_screens, photo_upload_screen.
final foldersProvider = FutureProvider<List<Folder>>(
  (ref) => ref.watch(albumRepositoryProvider).folders(),
);

/// 날짜 보기에 지금까지 받은 사진. [hasMore]면 더 받을 쪽이 있다.
class DateFeed {
  const DateFeed({
    required this.groups,
    required this.hasMore,
    this.loadingMore = false,
  });

  final List<DayGroup> groups;
  final bool hasMore;
  final bool loadingMore;
}

/// 날짜별로 묶은 사진(최근 날부터). 앨범 날짜 보기. 처음에 한 쪽만 받고, 끝까지 내리면 [loadMore]로 다음 쪽을 붙인다.
/// 쪽마다 받는 이유: 사진이 수천 장인 가족(20명 넘는 대가족이면 몇 달이면 넘는다)도 첫 화면이 바로 뜨고, 데이터를 아낀다.
/// 쓰는 곳: album_screen(_DateView).
class ByDateController extends AsyncNotifier<DateFeed> {
  final List<Photo> _photos = [];
  String? _cursor;

  @override
  Future<DateFeed> build() async {
    _photos.clear();
    final page = await ref.watch(albumRepositoryProvider).photoPage();
    _photos.addAll(page.photos);
    _cursor = page.nextCursor;
    return _feed();
  }

  DateFeed _feed({bool loadingMore = false}) => DateFeed(
    groups: groupByDay(_photos),
    hasMore: _cursor != null,
    loadingMore: loadingMore,
  );

  /// 다음 쪽을 받아 붙인다. 이미 받는 중이거나 끝이면 아무것도 안 한다.
  /// 실패하면 지금까지 받은 목록은 그대로 두고(화면이 에러로 바뀌지 않게) 안내만 띄운다. 다시 내리면 다시 시도한다.
  Future<void> loadMore() async {
    final current = state.value;
    final cursor = _cursor;
    if (current == null || current.loadingMore || cursor == null) {
      return;
    }
    state = AsyncData(_feed(loadingMore: true));
    try {
      final page = await ref
          .read(albumRepositoryProvider)
          .photoPage(cursor: cursor);
      _photos.addAll(page.photos);
      _cursor = page.nextCursor;
      state = AsyncData(_feed());
    } on Exception catch (error) {
      debugPrint('사진 다음 쪽 받기 실패: $error');
      state = AsyncData(_feed());
      showAppNotice('사진을 더 불러오지 못했어요. 잠시 뒤 다시 내려 주세요');
    }
  }
}

final byDateProvider = AsyncNotifierProvider<ByDateController, DateFeed>(
  ByDateController.new,
);

/// 연도별 사진 수와 표지. 앨범 연도 보기.
/// 쓰는 곳: album_screen.
final byYearProvider = FutureProvider<List<YearSummary>>(
  (ref) => ref.watch(albumRepositoryProvider).byYear(),
);

/// 1년 전 오늘 사진 묶음. 없으면 null이라 앨범 화면이 그 칸을 숨긴다.
/// 쓰는 곳: album_screen.
final memoryProvider = FutureProvider<Memory?>(
  (ref) => ref.watch(albumRepositoryProvider).memory(),
);

/// 폴더 하나. 키는 폴더 id.
/// 쓰는 곳: folder_screens, photo_detail_screen.
final folderProvider = FutureProvider.family<Folder, String>(
  (ref, id) => ref.watch(albumRepositoryProvider).folder(id),
);

/// 폴더 안 사진들. 키는 폴더 id.
/// 쓰는 곳: folder_screens, photo_detail_screen.
final folderPhotosProvider = FutureProvider.family<List<Photo>, String>(
  (ref, id) => ref.watch(albumRepositoryProvider).photosInFolder(id),
);

/// 최근 사진. 새 폴더를 만들 때 넣을 사진을 고르는 데 쓴다.
/// 쓰는 곳: folder_screens.
final recentPhotosProvider = FutureProvider<List<Photo>>(
  (ref) => ref.watch(albumRepositoryProvider).recentPhotos(),
);

/// 사진 하나(하트 포함). 키는 사진 id. 지워진 사진이면 GoneFailure로 실패 화면을 띄운다.
/// 쓰는 곳: photo_comments_screen, photo_detail_screen.
final photoProvider = FutureProvider.family<Photo, String>(
  (ref, id) => ref.watch(albumRepositoryProvider).photo(id),
);

/// 사진 댓글. 키는 사진 id.
/// 쓰는 곳: photo_comments_screen.
final photoCommentsProvider = FutureProvider.family<List<PhotoComment>, String>(
  (ref, id) => ref.watch(albumRepositoryProvider).comments(id),
);

/// 사진을 올리거나 옮긴 뒤 앨범 화면을 모두 새로 불러온다.
void invalidateAlbum(WidgetRef ref) {
  ref
    ..invalidate(albumCountProvider)
    ..invalidate(todayPicksProvider)
    ..invalidate(dailyMonthProvider)
    ..invalidate(foldersProvider)
    ..invalidate(byDateProvider)
    ..invalidate(byYearProvider)
    ..invalidate(folderProvider)
    ..invalidate(folderPhotosProvider)
    ..invalidate(recentPhotosProvider)
    ..invalidate(photoProvider);
}
