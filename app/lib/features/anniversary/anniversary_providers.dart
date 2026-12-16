import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/session.dart';
import '../../core/api/media_uploader.dart';
import 'data/api_anniversary_repository.dart';

import 'data/anniversary_models.dart';
import 'data/anniversary_repository.dart';
import 'data/fake_anniversary_repository.dart';

/// 기념일과 위시리스트 리포지토리 바인딩(위시는 기념일 탭 안에 있어 같은 리포지토리를 쓴다).
/// 쓰는 곳: anniversaries_screen, anniversary_add_screen, wish_add_screen.
final anniversaryRepositoryProvider = Provider<AnniversaryRepository>(
  (ref) => useApi
      ? ApiAnniversaryRepository(
          ref.watch(apiClientProvider),
          ref.watch(mediaUploaderProvider),
          watchFamilyId(ref),
        )
      : FakeAnniversaryRepository(),
);

/// 다가오는 기념일, 가까운 날부터.
/// 쓰는 곳: anniversaries_screen, anniversary_add_screen, more_screen, wish_detail_screen, wishlist_screen.
final upcomingAnniversariesProvider = FutureProvider<List<Anniversary>>(
  (ref) => ref.watch(anniversaryRepositoryProvider).upcoming(),
);

/// 기념일 하나. 키는 기념일 id. 고치기 화면이 처음 값으로 쓴다.
/// 쓰는 곳: anniversary_add_screen.
final anniversaryProvider = FutureProvider.family<Anniversary, String>(
  (ref, id) => ref.watch(anniversaryRepositoryProvider).anniversary(id),
);

/// 기념일 알림 설정(당일, 일주일 전).
/// 쓰는 곳: anniversaries_screen.
final anniversarySettingsProvider = FutureProvider<AnniversarySettings>(
  (ref) => ref.watch(anniversaryRepositoryProvider).settings(),
);

/// 구성원별 위시 개수. 키는 구성원 id.
/// 쓰는 곳: anniversaries_screen, wish_add_screen, wishlist_screen.
final wishCountsProvider = FutureProvider<Map<String, int>>(
  (ref) => ref.watch(anniversaryRepositoryProvider).wishCounts(),
);

/// 한 사람의 위시 목록. 키는 구성원 id.
/// 쓰는 곳: wish_add_screen, wishlist_screen.
final wishesOfProvider = FutureProvider.family<List<Wish>, String>(
  (ref, memberId) =>
      ref.watch(anniversaryRepositoryProvider).wishesOf(memberId),
);

/// 위시 하나. 키는 위시 id.
/// 쓰는 곳: wish_add_screen, wish_detail_screen.
final wishProvider = FutureProvider.family<Wish, String>(
  (ref, id) => ref.watch(anniversaryRepositoryProvider).wish(id),
);
