import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/session.dart';
import 'data/api_family_repository.dart';
import 'data/family_models.dart';
import 'data/family_repository.dart';
import 'data/fake_family_repository.dart';

/// 리포지토리 바인딩. Spring의 @Bean 하나를 바꿔 끼우는 것과 같다.
/// 서버 주소가 있으면(useApi) 서버 구현을, 없으면 가짜를 쓴다.
/// 가족 ID를 watch하는 이유: 가족을 바꾸면 이 리포지토리를 쓰는 모든 provider가 새 가족 내용을 다시 불러오게 하려고.
final familyRepositoryProvider = Provider<FamilyRepository>((ref) {
  if (!useApi) {
    return FakeFamilyRepository();
  }
  return ApiFamilyRepository(
    ref.watch(apiClientProvider),
    ref.watch(sessionProvider.notifier),
    watchFamilyId(ref),
  );
});

/// 지금 보고 있는 가족. 많은 화면이 구성원 이름과 색을 여기서 가져간다.
final currentFamilyProvider = FutureProvider<Family>(
  (ref) => ref.watch(familyRepositoryProvider).currentFamily(),
);

/// 내가 속한 가족들. 가족 바꾸기 시트.
/// 쓰는 곳: family_name_screen, family_switch_sheet.
final myFamiliesProvider = FutureProvider<List<FamilySummary>>(
  (ref) => ref.watch(familyRepositoryProvider).myFamilies(),
);

/// 지금 살아 있는 초대 링크와 그 링크로 들어온 사람들.
/// 쓰는 곳: invite_family_screen.
final currentInviteProvider = FutureProvider<CurrentInvite>(
  (ref) => ref.watch(familyRepositoryProvider).currentInvite(),
);

/// 살아 있는 링크가 있으면 그것을, 없으면 새로 받는다(새로 받으면 이전 링크는 무효).
/// 화면을 열 때마다 새 링크를 받지 않는 이유: 이미 단톡방에 올린 링크가 화면을 다시 열었다는 이유로 죽으면 안 되기 때문이다.
/// 쓰는 곳: invite_family_screen.
final inviteLinkProvider = FutureProvider<InviteLink>((ref) async {
  final repository = ref.watch(familyRepositoryProvider);
  final current = await repository.currentInvite();
  return current.link ?? await repository.issueInviteLink();
});

/// 가족 폰 상태(마지막 접속, 알림과 걸음 권한, 업데이트 필요).
/// 쓰는 곳: settings_screen.
final deviceHealthProvider = FutureProvider<List<DeviceHealth>>(
  (ref) => ref.watch(familyRepositoryProvider).deviceHealth(),
);

/// 내 이름과 캐릭터 색.
/// 쓰는 곳: my_profile_screen.
final myProfileProvider = FutureProvider<MyProfile>(
  (ref) => ref.watch(familyRepositoryProvider).myProfile(),
);
