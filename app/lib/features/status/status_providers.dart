import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/session.dart';
import 'data/api_status_repository.dart';

import '../family/data/family_models.dart';
import '../family/family_providers.dart';

import 'data/fake_status_repository.dart';
import 'data/status_models.dart';
import 'data/status_repository.dart';

/// 상태 리포지토리 바인딩.
/// 쓰는 곳: family_status_screen, status_picker_screen.
final statusRepositoryProvider = Provider<StatusRepository>(
  (ref) => useApi
      ? ApiStatusRepository(ref.watch(apiClientProvider), watchFamilyId(ref))
      : FakeStatusRepository(),
);

/// 구성원들의 지금 상태.
/// 쓰는 곳: family_status_screen, home_screen, status_picker_screen.
final familyStatusesProvider = FutureProvider<List<MemberStatus>>(
  (ref) => ref.watch(statusRepositoryProvider).familyStatuses(),
);

/// 구성원과 상태를 묶은 줄. 나를 맨 앞에 둔다.
typedef MemberWithStatus = ({Member member, MemberStatus status});

/// 구성원 정보와 상태를 묶은 줄. 가족을 나간 사람의 상태는 뺀다. 두 Provider를 합쳐 화면이 따로 맞추지 않게 한다.
/// 쓰는 곳: family_status_screen, home_screen.
final memberStatusesProvider = FutureProvider<List<MemberWithStatus>>((
  ref,
) async {
  final family = await ref.watch(currentFamilyProvider.future);
  final statuses = await ref.watch(familyStatusesProvider.future);

  // 상태를 한 번도 안 올린 사람도 줄에 나오게 "상태 없음"으로 채운다.
  // 서버가 상태 있는 사람만 돌려주면 막 만든 가족의 홈 줄이 텅 비어 보이기 때문이다.
  // 순서: 서버가 준 순서(나 먼저), 그 뒤에 상태 없는 사람을 가족 목록 순서대로.
  final rows = statuses
      .where((status) => family.members.any((m) => m.id == status.memberId))
      .map(
        (status) =>
            (member: family.memberById(status.memberId), status: status),
      )
      .toList();
  final shown = rows.map((row) => row.member.id).toSet();
  for (final member in family.members) {
    if (shown.contains(member.id)) {
      continue;
    }
    final empty = MemberStatus(
      memberId: member.id,
      options: const [],
      updatedLabel: '',
    );
    if (member.isMe) {
      rows.insert(0, (member: member, status: empty));
    } else {
      rows.add((member: member, status: empty));
    }
  }
  return rows;
});
