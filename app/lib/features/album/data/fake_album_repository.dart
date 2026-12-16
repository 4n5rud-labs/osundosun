import '../../../core/data/app_failure.dart';
import '../../../core/data/fake_latency.dart';
import '../../../core/util/date_format.dart';
import '../../family/data/fake_family_repository.dart';
import 'album_models.dart';
import 'album_repository.dart';

/// 서버 연결 전까지 쓰는 메모리 속 가짜 AlbumRepository. 화면 테스트(screens_smoke_test)와 개발 중 화면 확인에 쓴다.
/// 모든 메서드는 fakeLatency로 짧게 기다려 실제 네트워크처럼 불러오는 중 화면이 보이게 한다. 앱을 끄면 바뀐 내용은 사라진다.
/// API 구현이 생기면 album의 *_providers.dart에서 이 클래스 대신 그것을 돌려주고, 이 파일은 테스트용으로 남긴다.
class FakeAlbumRepository implements AlbumRepository {
  FakeAlbumRepository() {
    final today = KDate.dateOnly(DateTime.now());
    DateTime day(int offset, [int hour = 12]) =>
        today.add(Duration(days: offset, hours: hour));

    const mom = FakeFamilyRepository.momId;
    const dad = FakeFamilyRepository.dadId;
    const sister = FakeFamilyRepository.sisterId;
    const me = FakeFamilyRepository.meId;

    _folders.addAll(const {
      'folder-gangneung': '강릉 가족 여행',
      'folder-dad-birthday': '아빠 생신',
      'folder-holiday': '명절',
      'folder-garden': '아빠 텃밭',
      'folder-kongi': '우리 강아지 콩이',
      'folder-bucket': '버킷리스트',
    });

    var seed = 0;
    Photo photo(
      String uploader,
      DateTime at,
      String? folder, {
      String? caption,
      String? place,
      int hearts = 0,
      int comments = 0,
    }) {
      seed++;
      return Photo(
        id: 'p$seed',
        uploaderId: uploader,
        takenAt: at,
        colorSeed: seed,
        folderId: folder,
        caption: caption,
        place: place,
        hearts: hearts,
        commentCount: comments,
      );
    }

    _photos.addAll([
      photo(mom, day(0, 9), null, caption: '아침 산책길에 핀 국화'),
      photo(sister, day(0, 11), null),
      photo(dad, day(0, 13), 'folder-garden', caption: '올해 마지막 고추'),
      photo(mom, day(0, 15), null),
      photo(sister, day(0, 16), null),
      photo(
        sister,
        day(-1, 16),
        'folder-gangneung',
        caption: '엄마 아빠 뒷모습 몰래 찍음',
        place: '강릉 안목해변',
        hearts: 3,
        comments: 3,
      ),
      for (var i = 0; i < 6; i++)
        photo(i.isEven ? sister : me, day(-1, 10 + i), 'folder-gangneung'),
      for (var i = 0; i < 3; i++) photo(mom, day(-2, 9 + i), 'folder-kongi'),
      for (var i = 0; i < 4; i++)
        photo(dad, day(-9, 18), 'folder-dad-birthday'),
      for (var i = 0; i < 5; i++) photo(mom, day(-40, 12), 'folder-holiday'),
      for (var i = 0; i < 3; i++) photo(me, day(-365, 15), 'folder-kongi'),
      for (var i = 0; i < 3; i++) photo(dad, day(-500, 11), 'folder-garden'),
      for (var i = 0; i < 3; i++) photo(mom, day(-800, 11), 'folder-holiday'),
    ]);

    _comments['p6'] = const [
      PhotoComment(
        id: 'pc1',
        authorId: mom,
        text: '이거 언제 찍었어? 하나도 몰랐네',
        timeLabel: '어제',
      ),
      PhotoComment(
        id: 'pc2',
        authorId: dad,
        text: '엄마 뒷모습이 제일 젊어 보인다',
        timeLabel: '어제',
      ),
      PhotoComment(
        id: 'pc3',
        authorId: sister,
        text: '두 분 걷는 속도까지 똑같음',
        timeLabel: '방금',
      ),
    ];
  }

  static const bucketFolderId = 'folder-bucket';

  final Map<String, String> _folders = {};
  final List<Photo> _photos = [];
  final Map<String, List<PhotoComment>> _comments = {};
  int _seq = 1000;

  /// 숫자가 너무 작아 보이지 않게, 목 데이터 사진 수에 이만큼 더해 보여 준다.
  static const _archiveOffset = 1240;

  List<Photo> get _newestFirst =>
      [..._photos]..sort((a, b) => b.takenAt.compareTo(a.takenAt));

  Folder _folderOf(String id) {
    final photos = _newestFirst.where((p) => p.folderId == id).toList();
    String? range;
    if (photos.isNotEmpty) {
      final first = photos.last.takenAt;
      final last = photos.first.takenAt;
      range = KDate.sameDay(first, last)
          ? KDate.monthDay(first)
          : '${KDate.monthDay(first)}부터 ${KDate.monthDay(last)}까지';
    }
    return Folder(
      id: id,
      name: _folders[id]!,
      photoCount: photos.length,
      covers: photos.take(3).toList(),
      rangeLabel: range,
      locked: id == bucketFolderId,
    );
  }

  @override
  Future<int> totalCount() =>
      fakeLatency(() => _photos.length + _archiveOffset);

  @override
  Future<List<TodayPick>> todayPicks() => fakeLatency(() {
    final today = DateTime.now();
    final picks = <String, Photo>{};
    for (final photo in _newestFirst.reversed) {
      if (KDate.sameDay(photo.takenAt, today)) {
        picks.putIfAbsent(photo.uploaderId, () => photo);
      }
    }
    return picks.entries
        .map((e) => TodayPick(memberId: e.key, photo: e.value))
        .toList();
  });

  @override
  Future<List<DailyDay>> dailyMonth(DateTime month) => fakeLatency(() {
    final byDay = <DateTime, Map<String, Photo>>{};
    for (final photo in _newestFirst.reversed) {
      final at = photo.takenAt;
      if (at.year != month.year || at.month != month.month) {
        continue;
      }
      byDay
          .putIfAbsent(KDate.dateOnly(at), () => {})
          .putIfAbsent(photo.uploaderId, () => photo);
    }
    final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
    return [
      for (final day in days)
        DailyDay(
          date: day,
          picks: byDay[day]!.entries
              .map((e) => TodayPick(memberId: e.key, photo: e.value))
              .toList(),
        ),
    ];
  });

  @override
  Future<List<Folder>> folders() =>
      fakeLatency(() => _folders.keys.map(_folderOf).toList());

  @override
  Future<PhotoPage> photoPage({String? cursor, int pageSize = 120}) =>
      fakeLatency(() {
        final all = _newestFirst.toList();
        final start = cursor == null ? 0 : int.parse(cursor);
        final end = (start + pageSize).clamp(0, all.length);
        return PhotoPage(
          photos: all.sublist(start, end),
          nextCursor: end < all.length ? '$end' : null,
        );
      });

  @override
  Future<List<YearSummary>> byYear() => fakeLatency(() {
    final years = <int, List<Photo>>{};
    for (final photo in _newestFirst) {
      years.putIfAbsent(photo.takenAt.year, () => []).add(photo);
    }
    const notes = {0: '여행 3번', 1: '콩이가 온 해'};
    final entries = years.entries.toList();
    return [
      for (var i = 0; i < entries.length; i++)
        YearSummary(
          year: entries[i].key,
          count: entries[i].value.length + 300 + i * 100,
          covers: entries[i].value.take(3).toList(),
          note: notes[i],
        ),
    ];
  });

  @override
  Future<Memory?> memory() => fakeLatency(() {
    final target = DateTime.now().subtract(const Duration(days: 365));
    final photos = _photos
        .where((p) => KDate.sameDay(p.takenAt, target))
        .toList();
    if (photos.isEmpty) {
      return null;
    }
    return Memory(date: target, photos: photos);
  });

  @override
  Future<Folder> folder(String id) => fakeLatency(() {
    if (!_folders.containsKey(id)) {
      throw const GoneFailure(what: GoneWhat.photo);
    }
    return _folderOf(id);
  });

  @override
  Future<List<Photo>> photosInFolder(String folderId) => fakeLatency(
    () => _newestFirst.where((p) => p.folderId == folderId).toList(),
  );

  @override
  Future<List<Photo>> recentPhotos() =>
      fakeLatency(() => _newestFirst.take(24).toList());

  Photo _find(String id) {
    final found = _photos.where((p) => p.id == id).firstOrNull;
    if (found == null) {
      throw const GoneFailure(what: GoneWhat.photo);
    }
    return found;
  }

  void _replace(Photo next) {
    _photos[_photos.indexWhere((p) => p.id == next.id)] = next;
  }

  @override
  Future<Photo> photo(String id) => fakeLatency(() => _find(id));

  @override
  Future<List<PhotoComment>> comments(String photoId) =>
      fakeLatency(() => _comments[photoId] ?? const []);

  @override
  Future<void> addComment(String photoId, String text) => fakeLatency(() {
    _comments[photoId] = [
      ...?_comments[photoId],
      PhotoComment(
        id: 'pc-new-${_seq++}',
        authorId: FakeFamilyRepository.meId,
        text: text,
        timeLabel: '방금',
      ),
    ];
    final photo = _find(photoId);
    _replace(photo.copyWith(commentCount: photo.commentCount + 1));
  });

  @override
  Future<Photo> toggleHeart(String photoId) => fakeLatency(() {
    final photo = _find(photoId);
    final next = photo.copyWith(
      heartedByMe: !photo.heartedByMe,
      hearts: photo.hearts + (photo.heartedByMe ? -1 : 1),
    );
    _replace(next);
    return next;
  });

  @override
  Future<void> moveToFolder(List<String> photoIds, String folderId) =>
      fakeLatency(() {
        for (final id in photoIds) {
          _replace(_find(id).copyWith(folderId: folderId));
        }
      });

  @override
  Future<Folder> createFolder(String name, List<String> photoIds) =>
      fakeLatency(() {
        final id = 'folder-${_seq++}';
        _folders[id] = name;
        for (final photoId in photoIds) {
          _replace(_find(photoId).copyWith(folderId: id));
        }
        return _folderOf(id);
      });

  @override
  Future<UploadResult> upload(
    UploadDraft draft, {
    void Function(int done, int total)? onProgress,
  }) => fakeLatency(milliseconds: 800, () {
    onProgress?.call(draft.filePaths.length, draft.filePaths.length);
    final created = [
      for (final path in draft.filePaths)
        Photo(
          id: 'p-up-${_seq++}',
          uploaderId: FakeFamilyRepository.meId,
          takenAt: DateTime.now(),
          colorSeed: _seq,
          folderId: draft.folderId,
          caption: draft.caption,
          localPath: path,
        ),
    ];
    _photos.addAll(created);
    return UploadResult(photos: created);
  });

  @override
  Future<Folder> renameFolder(String folderId, String name) => fakeLatency(() {
    _folders[folderId] = name;
    return _folderOf(folderId);
  });

  @override
  Future<void> deleteFolder(String folderId) => fakeLatency(() {
    _folders.remove(folderId);
    for (final photo in _photos.where((p) => p.folderId == folderId).toList()) {
      _replace(photo.copyWith(clearFolder: true));
    }
  });

  @override
  Future<void> removeFromFolder(List<String> photoIds) => fakeLatency(() {
    for (final id in photoIds) {
      _replace(_find(id).copyWith(clearFolder: true));
    }
  });

  @override
  Future<Photo> updatePhoto(String photoId, {String? caption, String? place}) =>
      fakeLatency(() {
        final next = _find(photoId)
            .copyWith(caption: caption, place: place, clearText: true);
        _replace(next);
        return next;
      });

  @override
  Future<void> deletePhoto(String photoId) => fakeLatency(() {
    _photos.removeWhere((p) => p.id == photoId);
    _comments.remove(photoId);
  });

  @override
  Future<void> deleteComment(String photoId, String commentId) =>
      fakeLatency(() {
        _comments[photoId] = [
          ...?_comments[photoId]?.where((c) => c.id != commentId),
        ];
        final photo = _find(photoId);
        _replace(photo.copyWith(commentCount: photo.commentCount - 1));
      });
}
