import 'album_models.dart';

/// 앨범 데이터의 경계. 화면과 Provider는 이 인터페이스만 알고, 구현은 albumRepositoryProvider에서 고른다(지금은 FakeAlbumRepository).
/// 서버 API는 /api/v1/families/{familyId}/album, /photos, /album/folders 아래에 있다. API 구현을 만들 때 메서드마다 적힌 경로를 부르면 된다.
abstract interface class AlbumRepository {
  /// 가족 사진 전체 장 수. GET .../album의 photoCount.
  Future<int> totalCount();

  /// 오늘 가족이 고른 오늘의 한 장들. GET .../album의 today.
  Future<List<TodayPick>> todayPicks();

  /// 오늘의 한 장 모음. [month]의 해와 달만 본다. 최근 날부터.
  Future<List<DailyDay>> dailyMonth(DateTime month);

  /// 폴더 목록. GET .../album/folders.
  Future<List<Folder>> folders();

  /// GET .../photos?cursor=&size=. 찍은 때 최신순 한 쪽([pageSize]장). 날짜 보기가 끝까지 내리면 다음 쪽을 부른다.
  Future<PhotoPage> photoPage({String? cursor, int pageSize = 120});

  /// 연도별 사진 수. GET .../album의 years.
  Future<List<YearSummary>> byYear();

  /// 1년 전 오늘. 없으면 null. GET .../album의 memory.
  Future<Memory?> memory();

  /// 폴더 하나. 목록에서 찾는다(서버에 폴더 하나만 받는 API는 없다).
  Future<Folder> folder(String id);

  /// 폴더 안 사진. GET .../photos?folderId=.
  Future<List<Photo>> photosInFolder(String folderId);

  /// 폴더 만들기 화면에서 고를 최근 사진. GET .../photos 첫 쪽.
  Future<List<Photo>> recentPhotos();

  /// 사진 상세. GET .../photos/{id}. 없으면 [GoneFailure](404 PHOTO_NOT_FOUND).
  Future<Photo> photo(String id);

  /// 사진 댓글, 쓴 순서대로. 사진 상세 응답에 같이 온다.
  Future<List<PhotoComment>> comments(String photoId);

  /// POST .../photos/{id}/comments.
  Future<void> addComment(String photoId, String text);

  /// 내가 눌렀으면 DELETE, 아니면 PUT .../photos/{id}/heart. 바뀐 사진을 돌려줘 화면이 다시 부르지 않게 한다.
  Future<Photo> toggleHeart(String photoId);

  /// 여러 장을 폴더로 옮긴다. PUT .../photos/folder. 하나라도 가족 사진이 아니면 하나도 옮기지 않는다.
  Future<void> moveToFolder(List<String> photoIds, String folderId);

  /// POST .../album/folders 다음에 PUT .../photos/folder.
  Future<Folder> createFolder(String name, List<String> photoIds);

  /// PUT .../album/folders/{id}. 버킷 폴더는 BUCKET_FOLDER_LOCKED.
  Future<Folder> renameFolder(String folderId, String name);

  /// 폴더만 지운다. 안의 사진은 앨범에 그대로 남는다. DELETE .../album/folders/{id}.
  Future<void> deleteFolder(String folderId);

  /// 폴더에서 뺀다. PUT .../photos/folder에 folderId null.
  Future<void> removeFromFolder(List<String> photoIds);

  /// 올린 사람만 고친다. PUT .../photos/{id}. 남이면 403 NOT_PHOTO_UPLOADER.
  Future<Photo> updatePhoto(String photoId, {String? caption, String? place});

  /// 올린 사람만 지운다. DELETE .../photos/{id}.
  Future<void> deletePhoto(String photoId);

  /// 쓴 사람만 지운다. DELETE .../photos/{id}/comments/{commentId}.
  Future<void> deleteComment(String photoId, String commentId);

  /// 1. POST .../media/uploads로 서명된 주소를 받고 2. 파일을 그 주소로 PUT 하고 3. POST .../photos에 mediaId를 넘긴다. 올린 순서대로 돌려준다.
  /// 한 번에 [maxUploadPhotos]장까지. [onProgress]는 저장소에 한 장 올릴 때마다 (끝난 수, 전체)로 불린다.
  Future<UploadResult> upload(
    UploadDraft draft, {
    void Function(int done, int total)? onProgress,
  });
}
