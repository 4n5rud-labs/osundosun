import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/session.dart';
import '../../core/api/media_uploader.dart';
import 'data/api_bucket_repository.dart';

import 'data/bucket_models.dart';
import 'data/bucket_repository.dart';
import 'data/fake_bucket_repository.dart';

/// 버킷리스트 리포지토리 바인딩.
/// 쓰는 곳: bucket_form_screens, bucket_list_screen.
final bucketRepositoryProvider = Provider<BucketRepository>(
  (ref) => useApi
      ? ApiBucketRepository(
          ref.watch(apiClientProvider),
          ref.watch(mediaUploaderProvider),
          watchFamilyId(ref),
        )
      : FakeBucketRepository(),
);

/// 버킷 전체(해냈어요 포함).
/// 쓰는 곳: bucket_form_screens, bucket_list_screen.
final bucketItemsProvider = FutureProvider<List<BucketItem>>(
  (ref) => ref.watch(bucketRepositoryProvider).items(),
);

/// 버킷 하나(댓글, 나도, 해냈어요 사진 포함). 키는 버킷 id.
/// 쓰는 곳: bucket_form_screens, bucket_list_screen.
final bucketItemProvider = FutureProvider.family<BucketItem, String>(
  (ref, id) => ref.watch(bucketRepositoryProvider).item(id),
);

void invalidateBucket(WidgetRef ref) {
  ref
    ..invalidate(bucketItemsProvider)
    ..invalidate(bucketItemProvider);
}
