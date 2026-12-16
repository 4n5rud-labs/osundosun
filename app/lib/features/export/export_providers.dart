import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/session.dart';
import '../album/album_providers.dart';
import '../memo/memo_providers.dart';
import 'data/api_export_repository.dart';
import 'data/export_repository.dart';
import 'data/fake_export_repository.dart';

/// 내려받기 리포지토리 바인딩. 가짜 구현은 앨범과 메모 리포지토리에서 모아 만든다.
/// 서버 구현은 GET .../export 한 번으로 받는다.
final exportRepositoryProvider = Provider<ExportRepository>(
  (ref) => useApi
      ? ApiExportRepository(ref.watch(apiClientProvider), watchFamilyId(ref))
      : FakeExportRepository(
          ref.watch(albumRepositoryProvider),
          ref.watch(memoRepositoryProvider),
        ),
);

/// 내려받을 사진 주소와 메모 묶음. autoDispose라 화면을 나가면 버린다(주소가 1시간 뒤 만료되므로 오래 들고 있을 이유가 없다).
/// 쓰는 곳: export_screen.
final exportBundleProvider = FutureProvider.autoDispose<ExportBundle>(
  (ref) => ref.watch(exportRepositoryProvider).bundle(),
);
