/// 앨범 사진 한 장. 서버 PhotoResponse와 맞춘다.
/// [colorSeed]는 가짜 저장소가 그리는 색 사진용이고, API를 붙이면 원본과 작은 사진 주소(url, thumbUrl)로 바뀐다.
class Photo {
  const Photo({
    required this.id,
    required this.uploaderId,
    required this.takenAt,
    required this.colorSeed,
    this.folderId,
    this.place,
    this.caption,
    this.hearts = 0,
    this.heartedByMe = false,
    this.commentCount = 0,
    this.localPath,
    this.url,
    this.thumbUrl,
  });

  final String id;
  final String uploaderId;
  final DateTime takenAt;
  final int colorSeed;
  final String? folderId;
  final String? place;
  final String? caption;
  final int hearts;
  final bool heartedByMe;
  final int commentCount;

  /// 방금 이 폰에서 올린 사진의 파일 경로 (목 데이터에서 실제 사진을 보여 주려고).
  final String? localPath;

  /// 서버가 주는 원본 presigned 주소(사진 상세, 사진첩 저장).
  final String? url;

  /// 목록용 작은 사진 주소. 작은 사진이 없으면 서버가 원본 주소를 준다.
  final String? thumbUrl;

  /// [clearFolder]가 true면 폴더에서 뺀다.
  Photo copyWith({
    String? folderId,
    bool clearFolder = false,
    String? caption,
    String? place,
    bool clearText = false,
    int? hearts,
    bool? heartedByMe,
    int? commentCount,
  }) {
    return Photo(
      id: id,
      uploaderId: uploaderId,
      takenAt: takenAt,
      colorSeed: colorSeed,
      folderId: clearFolder ? null : folderId ?? this.folderId,
      place: clearText ? place : place ?? this.place,
      caption: clearText ? caption : caption ?? this.caption,
      hearts: hearts ?? this.hearts,
      heartedByMe: heartedByMe ?? this.heartedByMe,
      commentCount: commentCount ?? this.commentCount,
      localPath: localPath,
      url: url,
      thumbUrl: thumbUrl,
    );
  }
}

/// 앨범 폴더. [covers]는 표지로 보일 사진(최대 3장), [locked]는 버킷리스트 폴더(이름 바꾸기와 지우기를 막는다).
class Folder {
  const Folder({
    required this.id,
    required this.name,
    required this.photoCount,
    required this.covers,
    this.rangeLabel,
    this.locked = false,
  });

  final String id;
  final String name;

  /// 버킷리스트 폴더처럼 앱이 만든 폴더. 이름을 바꾸거나 지울 수 없다.
  final bool locked;
  final int photoCount;

  /// 표지 세 칸에 쓸 사진.
  final List<Photo> covers;
  final String? rangeLabel;
}

/// 사진 댓글. [timeLabel]은 "3분 전"처럼 이미 만든 글이다(API를 붙이면 createdAt을 받아 앱이 만든다).
class PhotoComment {
  const PhotoComment({
    required this.id,
    required this.authorId,
    required this.text,
    required this.timeLabel,
  });

  final String id;
  final String authorId;
  final String text;
  final String timeLabel;
}

/// 오늘의 한 장: 구성원마다 하루 한 장.
class TodayPick {
  const TodayPick({required this.memberId, required this.photo});

  final String memberId;
  final Photo photo;
}

/// 오늘의 한 장 모음의 하루. 고른 사람만 들어 있다.
class DailyDay {
  const DailyDay({required this.date, required this.picks});

  final DateTime date;
  final List<TodayPick> picks;
}

/// 날짜 보기의 하루 묶음.
/// 사진 한 쪽(찍은 때 최신순). [nextCursor]가 null이면 마지막 쪽이다. 서버 GET .../photos 응답과 같다.
class PhotoPage {
  const PhotoPage({required this.photos, this.nextCursor});

  final List<Photo> photos;
  final String? nextCursor;
}

/// 사진 목록을 날짜(폰 시간대)로 묶는다. 최신 날부터, 같은 날 안에서는 받은 순서 그대로.
/// 쓰는 곳: ByDateController(쪽을 이어 받을 때마다 다시 묶는다).
List<DayGroup> groupByDay(List<Photo> photos) {
  final groups = <DateTime, List<Photo>>{};
  for (final photo in photos) {
    final local = photo.takenAt.toLocal();
    groups
        .putIfAbsent(DateTime(local.year, local.month, local.day), () => [])
        .add(photo);
  }
  return groups.entries
      .map((entry) => DayGroup(date: entry.key, photos: entry.value))
      .toList();
}

class DayGroup {
  const DayGroup({required this.date, required this.photos});

  final DateTime date;
  final List<Photo> photos;
}

/// 연도 보기의 한 해. [note]는 "가장 많이 올린 달" 같은 한 줄.
class YearSummary {
  const YearSummary({
    required this.year,
    required this.count,
    required this.covers,
    this.note,
  });

  final int year;
  final int count;
  final List<Photo> covers;
  final String? note;
}

/// "1년 전 오늘" 묶음.
class Memory {
  const Memory({required this.date, required this.photos});

  final DateTime date;
  final List<Photo> photos;
}

/// 사진 올리기 화면의 입력값. [filePaths]는 폰 사진첩에서 고른 파일, [asTodayPick]이면 첫 장을 오늘의 한 장으로 고른다.
/// 사진 올리기 결과. [todayPickFailed]면 사진은 올라갔지만 오늘의 한 장으로 고르지 못했다.
/// 둘을 나눈 이유: 예전에는 오늘의 한 장 고르기만 실패해도 에러로 보여서, "다시 시도"를 누르면 같은 사진이 두 번 올라갔다.
class UploadResult {
  const UploadResult({required this.photos, this.todayPickFailed = false});

  final List<Photo> photos;
  final bool todayPickFailed;
}

/// 한 번에 올릴 수 있는 최대 장수. 서버 UploadPhotosRequest의 @Size(max = 30)과 같아야 한다.
const maxUploadPhotos = 30;

class UploadDraft {
  const UploadDraft({
    required this.filePaths,
    this.caption,
    this.folderId,
    this.asTodayPick = true,
  });

  final List<String> filePaths;
  final String? caption;
  final String? folderId;
  final bool asTodayPick;
}
