import '../device/app_update.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/album/ui/album_screen.dart';
import '../../features/album/ui/daily_photos_screen.dart';
import '../../features/album/ui/folder_screens.dart';
import '../../features/album/ui/photo_comments_screen.dart';
import '../../features/album/ui/photo_detail_screen.dart';
import '../../features/album/ui/photo_upload_screen.dart';
import '../../features/anniversary/ui/anniversaries_screen.dart';
import '../../features/anniversary/ui/anniversary_add_screen.dart';
import '../../features/anniversary/ui/wish_add_screen.dart';
import '../../features/anniversary/ui/wish_detail_screen.dart';
import '../../features/anniversary/ui/wishlist_screen.dart';
import '../../features/bucket/ui/bucket_form_screens.dart';
import '../../features/bucket/ui/bucket_list_screen.dart';
import '../../features/calendar/ui/calendar_screen.dart';
import '../../features/calendar/ui/calendar_share_screen.dart';
import '../../features/calendar/ui/event_detail_screen.dart';
import '../../features/calendar/ui/event_form_screen.dart';
import '../../features/daily_pick/ui/daily_pick_result_screen.dart';
import '../../features/daily_pick/ui/daily_pick_screen.dart';
import '../../features/daily_pick/ui/pick_history_screen.dart';
import '../../features/export/ui/export_screen.dart';
import '../../features/home/ui/home_screen.dart';
import '../../features/legal/ui/legal_screen.dart';
import '../../features/memo/ui/memo_board_screen.dart';
import '../../features/memo/ui/memo_edit_screen.dart';
import '../../features/memo/ui/memo_view_screen.dart';
import '../../features/more/ui/more_screen.dart';
import '../../features/notifications/ui/notification_settings_screen.dart';
import '../../features/notifications/ui/notifications_screen.dart';
import '../../features/onboarding/ui/create_family_screen.dart';
import '../../features/onboarding/ui/family_choice_screen.dart';
import '../../features/onboarding/ui/invite_family_screen.dart';
import '../../features/onboarding/ui/join_link_screen.dart';
import '../../features/onboarding/ui/join_profile_screen.dart';
import '../../features/onboarding/ui/nicknames_screen.dart';
import '../../features/onboarding/ui/permission_screen.dart';
import '../../features/onboarding/ui/start_screen.dart';
import '../../features/poll/ui/poll_create_screen.dart';
import '../../features/poll/ui/poll_list_screen.dart';
import '../../features/poll/ui/poll_screen.dart';
import '../../features/settings/ui/account_delete_screen.dart';
import '../../features/settings/ui/family_name_screen.dart';
import '../../features/settings/ui/members_screen.dart';
import '../../features/settings/ui/my_profile_screen.dart';
import '../../features/settings/ui/settings_screen.dart';
import '../../features/settings/ui/text_size_screen.dart';
import '../../features/status/ui/family_status_screen.dart';
import '../../features/status/ui/status_picker_screen.dart';
import '../../features/steps/ui/step_goal_screen.dart';
import '../../features/steps/ui/steps_screen.dart';
import '../api/api_client.dart';
import '../api/session.dart';
import '../data/app_failure.dart';
import '../widgets/failure_view.dart';
import '../widgets/tab_shell.dart';
import 'routes.dart';

/// 처음 열 화면. 로그인 상태가 생기기 전까지는 빌드할 때 바꿔 볼 수 있게 했다.
/// flutter run --dart-define=INITIAL_ROUTE=/home
const _initialRoute = String.fromEnvironment(
  'INITIAL_ROUTE',
  defaultValue: Routes.start,
);

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

/// 로그인 상태에 따라 갈 곳을 바꾼다. 서버에 붙었을 때만 쓴다(가짜 모드는 어디든 바로 연다).
/// Spring Security의 인증 진입점처럼, 화면마다 로그인 검사를 하지 않고 여기 한 곳에서 막는다.
///
/// - 로그인 전: 시작 화면과 약관만 열 수 있다. 초대 링크(/i/토큰)로 열렸으면 시작 화면에 next로 기억해 두고,
///   로그인하면 그 링크로 돌아간다. 초대 확인(GET /invites/{token})도 로그인이 필요해서다.
/// - 로그인했지만 가족이 없음(처음 가입): 가족 고르기, 가족 만들기, 링크로 들어가기, 약관만 열 수 있다.
/// - 로그인하고 가족도 있음: 시작 화면에 오면 next나 홈으로 보낸다.
///
/// 돌려주는 값: 보낼 경로, 그대로 두면 null(go_router 규칙).
String? sessionRedirect(Session session, Uri uri) {
  final path = uri.path;
  final atStart = path == Routes.start;
  final isLegal = path.startsWith('/legal/');
  final isInvite = path.startsWith('/i/') || path.startsWith(Routes.joinLink);

  if (!session.signedIn) {
    if (atStart || isLegal) {
      return null;
    }
    final next = isInvite ? uri.toString() : null;
    return Uri(
      path: Routes.start,
      queryParameters: next == null ? null : {'next': next},
    ).toString();
  }

  // next는 주소에 실려 오므로 초대 경로일 때만 믿는다. 아무 경로나 받으면 외부 링크로 엉뚱한 화면을 열 수 있다.
  final asked = atStart ? uri.queryParameters['next'] : null;
  final next =
      (asked != null &&
          (asked.startsWith('/i/') || asked.startsWith(Routes.joinLink)))
      ? asked
      : null;
  if (session.familyId == null) {
    final onboarding =
        isInvite ||
        isLegal ||
        path == Routes.familyChoice ||
        path == Routes.createFamily;
    if (onboarding) {
      return null;
    }
    return next ?? Routes.familyChoice;
  }
  if (atStart) {
    return next ?? Routes.home;
  }
  return null;
}

/// 앱 전체 경로표. Spring의 @RequestMapping을 한 파일에 모아 둔 것과 비슷하다.
///
/// 탭 네 개(홈, 캘린더, 앨범, 전체)만 탭 껍데기 안에 있고, 나머지 화면은 모두
/// 루트에 올라가서 탭 바를 덮는다. 같은 깊이에서 '/memo/new'처럼 고정 경로는
/// '/memo/:id'보다 먼저 둔다. go_router는 위에서부터 맞춰 보기 때문이다.
final appRouterProvider = Provider<GoRouter>((ref) {
  // 라우터를 새로 만들면 화면 쌓임이 날아가므로 세션을 watch하지 않는다.
  // 대신 세션이 바뀔 때마다 이 알림을 울려 redirect만 다시 돌린다.
  final sessionChanged = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => sessionChanged.value++);
  ref.listen(
    appUpdateProvider.select((release) => release?.blocks ?? false),
    (_, _) => sessionChanged.value++,
  );
  ref.onDispose(sessionChanged.dispose);

  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: useApi ? Routes.home : _initialRoute,
    refreshListenable: sessionChanged,
    redirect: (context, state) {
      if (!useApi) {
        return null;
      }
      // 업데이트가 꼭 필요하면 로그인보다 먼저 막는다. 옛 앱이 바뀐 API를 부르다 깨지는 것을 막으려는 서버 규칙(minVersion)이다.
      final required = ref.read(appUpdateProvider)?.blocks ?? false;
      if (required) {
        return state.uri.path == Routes.updateRequired
            ? null
            : Routes.updateRequired;
      }
      if (state.uri.path == Routes.updateRequired) {
        return Routes.home;
      }
      return sessionRedirect(ref.read(sessionProvider), state.uri);
    },
    errorBuilder: (context, state) =>
        const FailureScreen(failure: GoneFailure()),
    routes: [
      // 1. 처음 들어올 때
      _page(Routes.start, (_) => const StartScreen()),
      _page(Routes.familyChoice, (_) => const FamilyChoiceScreen()),
      _page(Routes.createFamily, (_) => const CreateFamilyScreen()),
      _page(
        Routes.inviteFamily,
        (state) => InviteFamilyScreen(
          onboarding: state.uri.queryParameters['from'] != 'settings',
        ),
      ),
      _page(Routes.joinLink, (_) => const JoinLinkScreen()),
      // 초대 링크를 눌러 앱이 열린 경우. 서버 InviteLinkController의 /i/{token}과 같은 경로라
      // App Links가 넘겨준 주소를 그대로 받는다. 로그인을 붙이면 로그인 전에는 로그인 뒤 이 경로로 돌아오게 redirect에서 처리한다.
      _page(
        '/i/:token',
        (state) => JoinLinkScreen(initialToken: state.pathParameters['token']),
      ),
      _page(
        Routes.joinProfile,
        (state) => switch (state.extra) {
          final JoinTarget target => JoinProfileScreen(target: target),
          // 링크 없이 바로 들어오면 링크부터 받는다.
          _ => const JoinLinkScreen(),
        },
      ),
      _page(Routes.onboardingNicknames, (_) => const NicknamesScreen()),
      _page(Routes.permission, (_) => const PermissionScreen()),

      // 탭 네 개. 탭마다 자기 화면 쌓임을 따로 기억한다.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => TabShell(shell: shell),
        branches: [
          _tab(Routes.home, const HomeScreen()),
          _tab(Routes.calendar, const CalendarScreen()),
          _tab(Routes.album, const AlbumScreen()),
          _tab(Routes.more, const MoreScreen()),
        ],
      ),

      // 2. 홈에서 들어가는 화면
      _page(Routes.familyStatus, (_) => const FamilyStatusScreen()),
      _page(Routes.statusPicker, (_) => const StatusPickerScreen()),
      _page(
        Routes.dailyPick,
        (state) => DailyPickScreen(preselectedMemberId: state.extra as String?),
      ),
      _page(Routes.pickHistory, (_) => const PickHistoryScreen()),
      _page(
        '/pick/result/:dateKey',
        (state) =>
            DailyPickResultScreen(dateKey: state.pathParameters['dateKey']!),
      ),
      _page(Routes.notifications, (_) => const NotificationsScreen()),

      // 3. 캘린더에서 들어가는 화면
      _page(
        Routes.eventAdd,
        (state) => EventFormScreen(initialDate: state.extra as DateTime?),
      ),
      _page(
        '/calendar/event/:id',
        (state) => EventDetailScreen(eventId: state.pathParameters['id']!),
      ),
      _page(
        '/calendar/event/:id/edit',
        (state) => EventFormScreen(eventId: state.pathParameters['id']),
      ),
      _page(Routes.anniversaries, (_) => const AnniversariesScreen()),
      _page(Routes.anniversaryAdd, (_) => const AnniversaryAddScreen()),
      _page(
        '/anniversaries/:id/edit',
        (state) =>
            AnniversaryAddScreen(anniversaryId: state.pathParameters['id']),
      ),
      _page(
        Routes.wishlist,
        (state) => WishlistScreen(initialMemberId: state.extra as String?),
      ),
      _page(Routes.wishAdd, (_) => const WishAddScreen()),
      _page(
        '/wishlist/:id/edit',
        (state) => WishAddScreen(wishId: state.pathParameters['id']),
      ),
      _page(
        '/wishlist/:id',
        (state) => WishDetailScreen(wishId: state.pathParameters['id']!),
      ),

      // 4. 앨범에서 들어가는 화면
      _page(
        Routes.folderNew,
        (state) => FolderNewScreen(
          initialPhotoIds: state.extra as List<String>? ?? const [],
        ),
      ),
      _page(
        '/album/folder/:id',
        (state) => FolderDetailScreen(folderId: state.pathParameters['id']!),
      ),
      _page(Routes.photoUpload, (_) => const PhotoUploadScreen()),
      _page(Routes.dailyPhotos, (_) => const DailyPhotosScreen()),
      _page(
        '/photo/:id',
        (state) => PhotoDetailScreen(photoId: state.pathParameters['id']!),
      ),
      _page(
        '/photo/:id/comments',
        (state) => PhotoCommentsScreen(photoId: state.pathParameters['id']!),
      ),
      _page(Routes.bucketList, (_) => const BucketListScreen()),
      _page(Routes.bucketAdd, (_) => const BucketAddScreen()),
      _page(
        '/bucket/:id',
        (state) => BucketDetailScreen(itemId: state.pathParameters['id']!),
      ),
      _page(
        '/bucket/:id/edit',
        (state) => BucketAddScreen(itemId: state.pathParameters['id']),
      ),
      _page(
        '/bucket/:id/done',
        (state) => BucketDoneScreen(itemId: state.pathParameters['id']!),
      ),

      // 5. 전체 탭에서 들어가는 화면
      _page(Routes.steps, (_) => const StepsScreen()),
      _page(Routes.stepGoal, (_) => const StepGoalScreen()),
      _page(Routes.memoBoard, (_) => const MemoBoardScreen()),
      _page(Routes.memoNew, (_) => const MemoEditScreen()),
      _page(
        '/memo/:id',
        (state) => MemoViewScreen(memoId: state.pathParameters['id']!),
      ),
      _page(
        '/memo/:id/edit',
        (state) => MemoEditScreen(memoId: state.pathParameters['id']),
      ),
      _page(Routes.pollList, (_) => const PollListScreen()),
      _page(
        Routes.pollCreate,
        (state) => PollCreateScreen(initialQuestion: state.extra as String?),
      ),
      _page(
        '/poll/:id',
        (state) => PollScreen(pollId: state.pathParameters['id']!),
      ),

      // 설정
      _page(Routes.settings, (_) => const SettingsScreen()),
      _page(
        Routes.notificationSettings,
        (_) => const NotificationSettingsScreen(),
      ),
      _page(Routes.calendarShare, (_) => const CalendarShareScreen()),
      _page(Routes.familyName, (_) => const FamilyNameScreen()),
      _page(Routes.myProfile, (_) => const MyProfileScreen()),
      _page(Routes.textSize, (_) => const TextSizeScreen()),
      _page(Routes.members, (_) => const MembersScreen()),
      _page(Routes.accountDelete, (_) => const AccountDeleteScreen()),
      _page(Routes.export, (_) => const ExportScreen()),
      _page(
        '/legal/:slug',
        (state) => LegalScreen(slug: state.pathParameters['slug']!),
      ),
      _page(Routes.nicknames, (_) => const NicknamesScreen(onboarding: false)),

      // 실패 화면
      _page(
        Routes.updateRequired,
        (_) => const FailureScreen(failure: UpdateRequiredFailure()),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

GoRoute _page(String path, Widget Function(GoRouterState state) builder) {
  return GoRoute(
    path: path,
    parentNavigatorKey: _rootKey,
    builder: (context, state) => builder(state),
  );
}

StatefulShellBranch _tab(String path, Widget screen) {
  return StatefulShellBranch(
    routes: [GoRoute(path: path, builder: (context, state) => screen)],
  );
}
