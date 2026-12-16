import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/session.dart';
import '../../core/widgets/feedback.dart';
import 'data/api_notification_repository.dart';

import 'data/notification_models.dart';
import 'data/fake_notification_repository.dart';
import 'data/notification_repository.dart';

/// 알림 리포지토리 바인딩.
/// 쓰는 곳: notification_settings_screen, notifications_screen.
final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => useApi
      ? ApiNotificationRepository(
          ref.watch(apiClientProvider),
          watchFamilyId(ref),
        )
      : FakeNotificationRepository(),
);

/// 알림함에 지금까지 받은 알림. [nextCursor]가 있으면 이전 알림이 더 있다.
class InboxFeed {
  const InboxFeed({required this.items, this.nextCursor, this.loading = false});

  final List<AppNotification> items;
  final String? nextCursor;
  final bool loading;

  bool get hasMore => nextCursor != null;
}

/// 알림함. 들어올 때마다 첫 쪽을 새로 받고(autoDispose), "이전 알림 더 보기"를 누르면 [loadMore]로 다음 쪽을 붙인다.
/// 쓰는 곳: notifications_screen.
class InboxController extends AsyncNotifier<InboxFeed> {
  @override
  Future<InboxFeed> build() async {
    final page = await ref.watch(notificationRepositoryProvider).inbox();
    return InboxFeed(items: page.items, nextCursor: page.nextCursor);
  }

  /// 다음 쪽을 붙인다. 실패하면 받은 목록은 그대로 두고 안내만 띄운다.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || current.loading || !current.hasMore) {
      return;
    }
    state = AsyncData(
      InboxFeed(
        items: current.items,
        nextCursor: current.nextCursor,
        loading: true,
      ),
    );
    try {
      final page = await ref
          .read(notificationRepositoryProvider)
          .inbox(cursor: current.nextCursor);
      state = AsyncData(
        InboxFeed(
          items: [...current.items, ...page.items],
          nextCursor: page.nextCursor,
        ),
      );
    } on Exception {
      state = AsyncData(current);
      showAppNotice('이전 알림을 불러오지 못했어요');
    }
  }
}

final inboxProvider =
    AsyncNotifierProvider.autoDispose<InboxController, InboxFeed>(
      InboxController.new,
    );

/// 안 읽은 알림이 있는지. 종 아이콘의 빨간 점.
/// 쓰는 곳: home_screen, more_screen, notifications_screen.
final hasUnreadProvider = FutureProvider<bool>(
  (ref) => ref.watch(notificationRepositoryProvider).hasUnread(),
);

/// 알림 설정.
/// 쓰는 곳: notification_settings_screen.
final notificationSettingsProvider = FutureProvider<NotificationSettings>(
  (ref) => ref.watch(notificationRepositoryProvider).settings(),
);
