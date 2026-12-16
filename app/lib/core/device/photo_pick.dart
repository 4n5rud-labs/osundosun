import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../widgets/feedback.dart';

/// 폰 사진 고르기. image_picker를 화면마다 직접 부르지 않고 이 클래스 하나로 모은다.
///
/// 왜 모으나: Android 사진 선택창은 처음 뜰 때 1초 넘게 걸린다. 그 사이에 한 번 더 부르면
/// (화면에 들어올 때 자동으로 연 것 + 사용자가 + 칸을 누른 것) 플러그인이
/// PlatformException(already_active)를 던졌고, 화면은 이를 "사진 접근을 허용했는지 확인해 주세요"로 보여 줘
/// 권한 문제처럼 보였다(2026-11-05 폰 로그로 확인). 그래서
/// 1) 고르는 중에 다시 부르면 새로 열지 않고 바로 빈 목록을 돌려준다.
///    진행 중인 결과를 같이 돌려주면 두 호출이 같은 사진을 두 번 담기 때문이다.
/// 2) 그래도 already_active가 오면 조용히 빈 결과로 본다.
/// 3) 그 밖의 실패만 에러 배너로 알리고 빈 결과를 돌려준다. 자세한 이유는 logcat에 남긴다.
///
/// 쓰는 곳: 사진 올리기([many]), 버킷 해냈어요([many]), 위시 올리기([one]).
/// 돌려주는 값: 고른 파일 목록. 취소, 중복 호출, 실패는 모두 빈 목록이라 화면은 비었는지만 보면 된다.
class PhotoPick {
  PhotoPick._();

  static final _picker = ImagePicker();
  static Future<List<XFile>>? _running;

  /// 긴 변 최대 픽셀. 요즘 폰 원본(4000px, 5~10MB)을 그대로 올리면 부모님 폰 데이터로 30장이 수백 MB가 된다.
  /// 2560px이면 큰 화면에서 확대해 봐도 충분하고 한 장이 1MB 안팎이다.
  /// image_picker는 줄일 때 EXIF(찍은 때 포함)를 새 파일로 옮겨 적는다(Android ExifDataCopier). 찍은 때 읽기는 그 값을 쓴다.
  static const _maxSide = 2560.0;
  static const _quality = 85;

  /// 여러 장 고르기. [limit]장까지 고르게 선택창에 알린다(Android 13 이상 사진 선택창이 지킨다).
  /// 선택창이 limit을 지키지 않는 폰도 있어서, 넘게 고르면 앞에서 [limit]장만 남기고 안내한다.
  /// limit이 1이면 한 장 고르기 창을 연다(pickMultiImage는 limit 2 이상만 받는다). 0 이하면 열지 않는다.
  static Future<List<XFile>> many({int limit = 30}) async {
    if (limit <= 0) {
      return const [];
    }
    if (limit == 1) {
      return one();
    }
    final picked = await _guard(
      () => _picker.pickMultiImage(
        limit: limit,
        maxWidth: _maxSide,
        maxHeight: _maxSide,
        imageQuality: _quality,
      ),
    );
    if (picked.length > limit) {
      showAppNotice('한 번에 $limit장까지 올릴 수 있어서 앞의 $limit장만 담았어요');
      return picked.sublist(0, limit);
    }
    return picked;
  }

  /// 한 장 고르기.
  static Future<List<XFile>> one() => _guard(() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: _maxSide,
      maxHeight: _maxSide,
      imageQuality: _quality,
    );
    return file == null ? <XFile>[] : [file];
  });

  static Future<List<XFile>> _guard(Future<List<XFile>> Function() open) {
    if (_running != null) {
      return Future.value(const []);
    }
    final future = _run(open);
    _running = future;
    return future.whenComplete(() => _running = null);
  }

  static Future<List<XFile>> _run(Future<List<XFile>> Function() open) async {
    try {
      return await open();
    } on Exception catch (error) {
      if (error is PlatformException && error.code == 'already_active') {
        return const [];
      }
      debugPrint('사진 고르기 실패: $error');
      showErrorBanner('사진을 열지 못했어요. 다시 해 주세요.');
      return const [];
    }
  }
}
