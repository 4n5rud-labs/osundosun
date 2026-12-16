import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import 'data/api_legal_repository.dart';

import 'data/fake_legal_repository.dart';
import 'data/legal_repository.dart';

/// 약관 리포지토리 바인딩.
final legalRepositoryProvider = Provider<LegalRepository>(
  (ref) => useApi
      ? ApiLegalRepository(ref.watch(apiClientProvider))
      : FakeLegalRepository(),
);

/// 약관 본문. 키는 terms 또는 privacy.
/// 쓰는 곳: legal_screen.
final legalDocumentProvider = FutureProvider.family<LegalDocument, String>(
  (ref, slug) => ref.watch(legalRepositoryProvider).document(slug),
);
