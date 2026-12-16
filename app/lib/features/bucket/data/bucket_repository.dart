import 'bucket_models.dart';

/// 버킷리스트의 경계. 서버는 /families/{id}/buckets.
abstract interface class BucketRepository {
  /// GET .../buckets.
  Future<List<BucketItem>> items();

  /// GET .../buckets/{id}. 없으면 [GoneFailure].
  Future<BucketItem> item(String id);

  /// POST .../buckets. 올린 사람은 자동으로 "나도"가 된다.
  Future<BucketItem> add(BucketDraft draft);

  /// 올린 사람만 고치고 지운다.
  Future<BucketItem> update(String id, BucketDraft draft);

  /// DELETE .../buckets/{id}.
  Future<void> delete(String id);

  /// POST .../buckets/{id}/comments.
  Future<BucketItem> addComment(String id, String text);

  /// 쓴 사람만 지운다.
  Future<BucketItem> deleteComment(String id, String commentId);

  /// PUT 또는 DELETE .../buckets/{id}/me-too.
  Future<BucketItem> toggleMeToo(String id);

  /// 해냈어요. 사진은 앨범으로 들어간다.
  Future<BucketItem> complete(
    String id, {
    required DateTime date,
    String? note,
    List<String> photoPaths,
  });
}
