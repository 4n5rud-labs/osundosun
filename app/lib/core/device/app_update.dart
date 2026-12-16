import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/api_client.dart';

/// 서버가 알려 주는 최신 앱 정보. GET /api/v1/app/version의 AppVersionResponse와 같은 모양이다.
class AppRelease {
  const AppRelease({
    required this.latestVersion,
    required this.downloadUrl,
    required this.releaseNotes,
    required this.updateAvailable,
    required this.updateRequired,
  });

  factory AppRelease.fromJson(Json json) => AppRelease(
    latestVersion: json['latestVersion'] as String? ?? '',
    downloadUrl: json['downloadUrl'] as String?,
    releaseNotes: json['releaseNotes'] as String? ?? '',
    updateAvailable: json['updateAvailable'] as bool? ?? false,
    updateRequired: json['updateRequired'] as bool? ?? false,
  );

  final String latestVersion;

  /// APK 주소. 서버에 아직 넣지 않았으면 null이고, 그때는 업데이트를 권하지 않는다(받을 곳이 없으므로).
  final String? downloadUrl;
  final String releaseNotes;

  /// 지금 버전이 최신보다 낮다. 설정 화면에 "새 버전 받기"를 보인다.
  final bool updateAvailable;

  /// 지금 버전이 서버가 받아 주는 최소 버전보다 낮다.
  final bool updateRequired;

  /// 라우터가 업데이트 화면으로 막을지. 받을 APK 주소가 없으면 막지 않는다.
  /// 막아 놓고 받을 곳이 없으면 앱을 아예 못 쓰게 되기 때문이다(서버 설정을 빠뜨린 경우, 로컬 개발 서버).
  bool get blocks => updateRequired && (downloadUrl ?? '').isNotEmpty;
}

/// 앱 업데이트 확인과 설치. 스토어 없이 APK로 나눠 주므로 스토어의 업데이트 기능을 이 클래스가 대신한다.
///
/// 상태 값: 마지막으로 확인한 [AppRelease]. 아직 확인 전이거나 확인에 실패했으면 null이다.
/// null이면 아무것도 막지 않는다. 인터넷이 잠깐 끊긴 것 때문에 앱을 못 쓰게 되면 안 되기 때문이다.
///
/// 쓰는 곳: app.dart(켤 때와 돌아올 때 [check]), 라우터 redirect([updateRequired]면 업데이트 화면),
/// 업데이트 화면과 설정 화면의 버튼([install]).
class AppUpdateController extends Notifier<AppRelease?> {
  /// 돌아올 때마다 묻지 않게 하는 간격. 가족 앱이라 하루에 몇 번 확인하면 충분하다.
  static const _interval = Duration(minutes: 30);

  DateTime? _checkedAt;

  @override
  AppRelease? build() => null;

  /// 서버에 지금 버전을 보내 업데이트가 필요한지 묻는다. 실패하면 이전 값을 그대로 둔다.
  /// [force]가 false면 [_interval] 안에 다시 부를 때 건너뛴다.
  Future<void> check({bool force = false}) async {
    final now = DateTime.now();
    final last = _checkedAt;
    if (!force && last != null && now.difference(last) < _interval) {
      return;
    }
    _checkedAt = now;
    try {
      final info = await PackageInfo.fromPlatform();
      final body = await ref
          .read(apiClientProvider)
          .getJson('/api/v1/app/version', query: {'current': info.version});
      state = AppRelease.fromJson(body);
    } catch (error) {
      debugPrint('업데이트 확인을 건너뜁니다: $error');
    }
  }

  /// 새 APK를 앱 안에서 받고 설치 창을 연다. [onProgress]는 0에서 1 사이 값을 받는다.
  ///
  /// 순서: 앱 전용 임시 폴더에 받기, 그다음 Android 설치 창 열기. 설치는 사용자가 "설치"를 눌러야 끝난다(Android 규칙).
  /// 처음 한 번은 Android가 "이 앱의 설치 허용"을 묻는다. 허용하고 돌아오면 버튼을 다시 누르면 된다.
  ///
  /// 받기나 열기가 실패하면 같은 주소를 브라우저로 연다. 브라우저 다운로드로라도 받을 수 있게 하는 마지막 길이다.
  /// 돌려주는 값: 설치 창이나 브라우저를 열었으면 true, 받을 주소가 없거나 둘 다 실패하면 false.
  Future<bool> install({void Function(double)? onProgress}) async {
    final url = state?.downloadUrl;
    if (url == null || url.isEmpty) {
      return false;
    }
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/osondoson-${state!.latestVersion}.apk');
      // 인증 헤더가 붙지 않게 ApiClient가 아닌 맨 Dio로 받는다. APK는 공개 버킷에 있다.
      await Dio().download(
        url,
        file.path,
        onReceiveProgress: (received, total) {
          if (total > 0) {
            onProgress?.call(received / total);
          }
        },
      );
      final result = await OpenFilex.open(
        file.path,
        type: 'application/vnd.android.package-archive',
      );
      if (result.type == ResultType.done) {
        return true;
      }
      debugPrint('설치 창을 열지 못했습니다: ${result.message}');
    } catch (error) {
      debugPrint('APK를 받지 못했습니다: $error');
    }
    try {
      return await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }
}

final appUpdateProvider = NotifierProvider<AppUpdateController, AppRelease?>(
  AppUpdateController.new,
);
