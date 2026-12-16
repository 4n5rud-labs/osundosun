import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/session.dart';
import 'data/api_poll_repository.dart';

import 'data/fake_poll_repository.dart';
import 'data/poll_models.dart';
import 'data/poll_repository.dart';

/// 투표 리포지토리 바인딩.
/// 쓰는 곳: poll_create_screen, poll_screen.
final pollRepositoryProvider = Provider<PollRepository>(
  (ref) => useApi
      ? ApiPollRepository(ref.watch(apiClientProvider), watchFamilyId(ref))
      : FakePollRepository(),
);

/// 투표 목록(진행 중이 먼저).
/// 쓰는 곳: poll_list_screen.
final pollsProvider = FutureProvider<List<Poll>>(
  (ref) => ref.watch(pollRepositoryProvider).polls(),
);

/// 투표 하나(선택지와 표). 키는 투표 id.
/// 쓰는 곳: poll_screen.
final pollProvider = FutureProvider.family<Poll, String>(
  (ref, id) => ref.watch(pollRepositoryProvider).poll(id),
);

void invalidatePolls(WidgetRef ref) {
  ref
    ..invalidate(pollsProvider)
    ..invalidate(pollProvider);
}
