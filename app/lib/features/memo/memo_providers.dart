import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/session.dart';
import 'data/api_memo_repository.dart';

import 'data/fake_memo_repository.dart';
import 'data/memo_models.dart';
import 'data/memo_repository.dart';

/// 메모 리포지토리 바인딩.
/// 쓰는 곳: export_providers, memo_edit_screen.
final memoRepositoryProvider = Provider<MemoRepository>(
  (ref) => useApi
      ? ApiMemoRepository(ref.watch(apiClientProvider), watchFamilyId(ref))
      : FakeMemoRepository(),
);

/// 내가 볼 수 있는 메모 목록.
/// 쓰는 곳: memo_board_screen.
final memosProvider = FutureProvider<List<Memo>>(
  (ref) => ref.watch(memoRepositoryProvider).memos(),
);

/// 메모 하나. 키는 메모 id.
/// 쓰는 곳: memo_edit_screen, memo_view_screen.
final memoProvider = FutureProvider.family<Memo, String>(
  (ref, id) => ref.watch(memoRepositoryProvider).memo(id),
);

void invalidateMemos(WidgetRef ref) {
  ref
    ..invalidate(memosProvider)
    ..invalidate(memoProvider);
}
