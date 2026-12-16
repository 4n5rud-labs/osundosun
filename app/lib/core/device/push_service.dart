import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../router/routes.dart';
import '../theme/app_colors.dart';

/// 푸시 알림(FCM). 서버 PushDispatcher가 보낸 알림을 받고, 누르면 그 화면을 연다.
///
/// 하는 일:
/// - 권한 묻기: Android 13부터 알림은 따로 허락받아야 한다.
/// - 등록: FCM 토큰을 PUT /me/devices로 서버에 알린다. 토큰이 바뀌면(앱 재설치, FCM이 갈아 끼움) 다시 알린다.
/// - 해제: 로그아웃 때 DELETE /me/devices/{deviceId}. 안 하면 로그아웃한 폰에 가족 알림이 계속 간다.
/// - 누르기: 알림 data의 kind와 targetId로 열 경로를 만든다. 알림함 화면(_open)과 같은 규칙이다.
/// - 앱이 켜져 있을 때: FCM은 화면 위에 알림을 띄우지 않고 onMessage로만 넘긴다. 그래서 flutter_local_notifications로 직접 띄운다.
///   꺼져 있거나 뒤에 있을 때는 시스템이 띄우므로 손대지 않는다(두 번 뜨지 않게).
///
/// Firebase 설정 파일(google-services.json)이 없는 빌드에서는 [ready]가 false이고 모든 일을 건너뛴다.
/// 쓰는 곳: DeviceSync(로그인 뒤 등록), SessionController.signOut(해제), PermissionScreen(권한).
class PushService {
  PushService(this._api, this._ready);

  final ApiClient _api;

  /// Firebase가 켜졌는지. main()이 [firebaseReadyProvider]로 넘긴다.
  final bool _ready;
  StreamSubscription<String>? _refresh;

  /// main()이 runApp 전에 부른다. 실패하면(설정 파일 없음) 푸시 없이 간다.
  static Future<bool> initializeFirebase() async {
    try {
      await Firebase.initializeApp();
      return true;
    } catch (error) {
      debugPrint('Firebase를 켜지 못해 푸시 없이 시작합니다: $error');
      return false;
    }
  }

  bool get ready => _ready;

  /// 권한 창을 띄운다. 이미 허락했거나 거절했으면 창 없이 지금 상태를 돌려준다.
  Future<bool> requestPermission() async {
    if (!_ready) {
      return false;
    }
    final settings = await FirebaseMessaging.instance.requestPermission();
    return _allowed(settings.authorizationStatus);
  }

  /// 기기 상태 보고(notificationsAllowed)에 쓴다. 창을 띄우지 않는다.
  Future<bool> allowed() async {
    if (!_ready) {
      return false;
    }
    final settings = await FirebaseMessaging.instance.getNotificationSettings();
    return _allowed(settings.authorizationStatus);
  }

  /// firebase_messaging 17은 getToken 대신 register()와 Installation ID(FID)를 권한다.
  /// 그래도 예전 토큰 API를 쓰는 이유: 서버 FcmPushSender는 FCM v1의 message.token으로 보내고, 이 값은 등록 토큰이어야 한다.
  /// FID 직접 보내기로 바꾸려면 서버 발송 방식도 같이 바꿔야 하므로, 그때 함께 옮긴다.
  ///
  /// 토큰을 서버에 알리고, 바뀔 때마다 다시 알린다. 권한이 없어도 등록은 해 둔다(나중에 허락하면 바로 받게).
  Future<void> register(String deviceId) async {
    if (!_ready) {
      return;
    }
    // ignore: deprecated_member_use
    final token = await FirebaseMessaging.instance.getToken();
    if (token != null) {
      await _send(deviceId, token);
    }
    await _refresh?.cancel();
    // ignore: deprecated_member_use
    _refresh = FirebaseMessaging.instance.onTokenRefresh.listen(
      (token) => unawaited(_send(deviceId, token).catchError((Object _) {})),
    );
  }

  /// 로그아웃 전에 부른다. 실패해도 로그아웃은 이어 간다(서버가 다음 발송에서 죽은 토큰을 버린다).
  Future<void> unregister(String deviceId) async {
    if (!_ready) {
      return;
    }
    await _refresh?.cancel();
    _refresh = null;
    try {
      await _api.delete('/api/v1/me/devices/$deviceId');
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken();
    } catch (_) {
      // 위 설명대로 무시한다.
    }
  }

  Future<void> _send(String deviceId, String token) => _api.put(
    '/api/v1/me/devices',
    body: {'deviceId': deviceId, 'token': token, 'platform': 'ANDROID'},
  );

  /// 알림을 누른 일을 모두 한 흐름으로 돌려준다. app.dart가 앱을 열 때 한 번 구독한다.
  ///
  /// 들어오는 곳 셋:
  /// - 꺼져 있던 앱을 FCM 알림으로 연 경우(getInitialMessage). 처음 한 번.
  /// - 뒤에 있던 앱을 FCM 알림으로 연 경우(onMessageOpenedApp).
  /// - 켜져 있을 때 우리가 띄운 알림을 누른 경우(로컬 알림 응답). 누르기 전에 앱이 꺼졌으면 다음 실행 때 launch details로 온다.
  ///
  /// 구독하는 동안 onMessage도 듣고, 켜져 있을 때 온 알림을 띄운다. 알 수 없는 kind는 흘려보낸다.
  Stream<PushTap> taps() {
    if (!_ready) {
      return const Stream.empty();
    }
    final controller = StreamController<PushTap>();
    final subscriptions = <StreamSubscription<RemoteMessage>>[];

    void add(Map<String, dynamic> data) {
      final tap = PushTap.from(data);
      if (tap != null && !controller.isClosed) {
        controller.add(tap);
      }
    }

    controller.onListen = () async {
      await _startLocal((data) => add(data));
      final launch = await _local.getNotificationAppLaunchDetails();
      final launchPayload = launch?.notificationResponse?.payload;
      if (launch?.didNotificationLaunchApp == true && launchPayload != null) {
        add(_decode(launchPayload));
      }
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) {
        add(initial.data);
      }
      subscriptions
        ..add(FirebaseMessaging.onMessageOpenedApp.listen((m) => add(m.data)))
        ..add(FirebaseMessaging.onMessage.listen(_showWhileOpen));
    };
    controller.onCancel = () async {
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
    };
    return controller.stream;
  }

  /// 앱이 켜져 있을 때와 꺼져 있을 때 같은 채널을 쓴다. AndroidManifest의 default_notification_channel_id와 같은 값이어야 한다.
  static const channelId = 'osondoson_default';

  static final _local = FlutterLocalNotificationsPlugin();

  /// 로컬 알림 플러그인을 켜고 채널을 만든다. 채널은 한 번 만들면 폰에 남고, 다시 만들어도 사용자가 바꾼 설정은 그대로다.
  Future<void> _startLocal(void Function(Map<String, dynamic>) onTap) async {
    await _local.initialize(
      settings: const InitializationSettings(
        // 상태 표시줄 아이콘은 Android가 흰 실루엣으로만 그린다. 컬러 앱 아이콘을 주면 흰 네모가 된다.
        android: AndroidInitializationSettings('@drawable/ic_notification'),
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null) {
          onTap(_decode(payload));
        }
      },
    );
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            channelId,
            '가족 알림',
            description: '가족이 올린 사진, 투표, 일정, 오늘의 한 명 알림',
            importance: Importance.high,
          ),
        );
  }

  /// 켜져 있을 때 온 FCM 알림을 띄운다. 누르면 같은 data로 [PushTap]을 만들도록 data 전체를 payload에 JSON으로 싣는다.
  /// 제목이 없는 알림(데이터만 온 경우)은 보여 줄 글이 없으므로 띄우지 않는다.
  Future<void> _showWhileOpen(RemoteMessage message) async {
    final notification = message.notification;
    final title = notification?.title;
    if (title == null) {
      return;
    }
    await _local.show(
      // 같은 id면 앞 알림을 덮는다. 메시지마다 다르게 둔다.
      id: message.hashCode & 0x7fffffff,
      title: title,
      body: notification?.body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          '가족 알림',
          importance: Importance.high,
          priority: Priority.high,
          color: AppColors.primary,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  static Map<String, dynamic> _decode(String payload) {
    try {
      return jsonDecode(payload) as Map<String, dynamic>;
    } catch (_) {
      return const {};
    }
  }

  static bool _allowed(AuthorizationStatus status) =>
      status == AuthorizationStatus.authorized ||
      status == AuthorizationStatus.provisional;
}

/// 알림 하나를 눌렀을 때 갈 곳. 다른 가족 알림이면 그 가족으로 바꾼 뒤 연다.
class PushTap {
  const PushTap({required this.familyId, required this.route});

  final String? familyId;
  final String route;

  /// 서버 PushDispatcher.dataOf의 키(kind, targetId, familyId)를 읽는다. 대상이 필요한데 없으면 null.
  static PushTap? from(Map<String, dynamic> data) {
    final kind = data['kind'] as String?;
    final target = data['targetId'] as String?;
    final route = switch (kind) {
      'NEW_MEMBER' => Routes.nicknames,
      'PICK_OPEN' => Routes.dailyPick,
      'PICK_RESULT' when target != null => Routes.dailyPickResult(target),
      'STATUS' || 'REACTION' => Routes.familyStatus,
      'PHOTO' when target != null => Routes.photoDetail(target),
      'POLL' when target != null => Routes.poll(target),
      'EVENT' when target != null => Routes.eventDetail(target),
      'ANNIVERSARY' => Routes.anniversaries,
      _ => null,
    };
    if (route == null) {
      return null;
    }
    return PushTap(familyId: data['familyId'] as String?, route: route);
  }
}

/// main()이 Firebase.initializeApp 결과로 덮어쓴다. 기본값은 꺼짐(가짜 모드, 테스트).
final firebaseReadyProvider = Provider<bool>((ref) => false);

final pushServiceProvider = Provider<PushService>(
  (ref) => PushService(
    ref.watch(apiClientProvider),
    ref.watch(firebaseReadyProvider),
  ),
);
