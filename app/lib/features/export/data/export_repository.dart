/// 전체 내려받기 묶음. 서버 GET /families/{id}/export 응답과 같다.
class ExportBundle {
  const ExportBundle({
    required this.familyName,
    required this.photos,
    required this.memoText,
    required this.memoCount,
    this.urlsExpireAt,
  });

  final String familyName;
  final List<ExportPhoto> photos;

  /// 사진 주소가 만료되는 때. 내려받기 화면이 이때가 가까워지면 남은 사진의 주소를 새로 받는다. 가짜 저장소는 null.
  final DateTime? urlsExpireAt;

  /// 내가 볼 수 있는 메모를 글 파일 하나로 묶은 것.
  final String memoText;
  final int memoCount;
}

/// 내려받을 사진 하나. [fileName]은 서버가 정한 "찍은때_id.확장자"라 이름순이 곧 시간순이다.
class ExportPhoto {
  const ExportPhoto({
    required this.fileName,
    this.id,
    this.url,
    this.localPath,
  });

  final String fileName;

  /// 서버 사진 id. 주소를 새로 받을 때 쓴다([ExportRepository.freshUrls]).
  final String? id;

  /// presigned 주소. 한 시간 안에 받아야 한다.
  final String? url;
  final String? localPath;
}

/// 전체 내려받기의 경계.
abstract interface class ExportRepository {
  /// GET .../families/{id}/export. 서버는 파일을 묶지 않고 주소 목록만 주고, 앱이 하나씩 받아 사진첩에 저장한다.
  Future<ExportBundle> bundle();

  /// POST .../export/photo-urls. 사진 id 200개까지의 새 주소(id에서 주소로)와 그 만료 시각.
  /// 첫 주소는 1시간짜리라 사진이 수천 장이면 다 받기 전에 만료된다. 그때 남은 사진을 묶어 다시 받는다.
  Future<({Map<String, String> urls, DateTime expiresAt})> freshUrls(
    List<String> photoIds,
  );
}
