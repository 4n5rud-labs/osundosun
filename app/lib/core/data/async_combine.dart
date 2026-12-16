import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 두 비동기 값을 하나로 묶는다. 하나라도 실패하면 실패, 둘 다 오면 데이터.
AsyncValue<(A, B)> combineAsync<A, B>(AsyncValue<A> a, AsyncValue<B> b) {
  if (a case AsyncError(:final error, :final stackTrace)) {
    return AsyncError(error, stackTrace);
  }
  if (b case AsyncError(:final error, :final stackTrace)) {
    return AsyncError(error, stackTrace);
  }
  if (a.hasValue && b.hasValue) {
    return AsyncData((a.requireValue, b.requireValue));
  }
  return const AsyncLoading();
}
