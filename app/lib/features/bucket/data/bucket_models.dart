import 'package:flutter/painting.dart';

/// 언제 하고 싶은지. 날짜 대신 대략적인 때를 고르게 한 것은 가족이 날짜를 정하기 전에 먼저 적어 두게 하려는 것이다.
enum BucketWhen {
  thisYear('올해 안에'),
  nextSpring('내년 봄'),
  holiday('명절에'),
  someday('언젠가');

  const BucketWhen(this.label);

  final String label;
}

/// 버킷 댓글.
class BucketComment {
  const BucketComment({
    required this.id,
    required this.authorId,
    required this.text,
  });

  final String id;
  final String authorId;
  final String text;
}

/// 버킷리스트 한 줄. [withIds]가 비면 다 같이, done 관련 값은 해냈어요를 누른 뒤에 채워진다.
class BucketItem {
  const BucketItem({
    required this.id,
    required this.title,
    required this.proposerId,
    required this.proposedAt,
    required this.withIds,
    required this.when,
    this.whenNote,
    this.meTooIds = const [],
    this.comments = const [],
    this.doneAt,
    this.doneNote,
    this.donePhotoSeeds = const [],
    this.donePhotoUrls = const [],
  });

  final String id;
  final String title;
  final String proposerId;
  final DateTime proposedAt;

  /// 함께할 사람. 비어 있으면 다 같이.
  final List<String> withIds;
  final BucketWhen when;

  /// "2027년 여름"처럼 직접 적은 때.
  final String? whenNote;
  final List<String> meTooIds;
  final List<BucketComment> comments;
  final DateTime? doneAt;
  final String? doneNote;

  /// 달성 사진. 앨범 "버킷리스트" 폴더로 들어간다.
  final List<int> donePhotoSeeds;

  /// 서버에 붙었을 때 달성 사진 주소(작은 사진, presigned). [donePhotoSeeds]와 같은 순서, 같은 길이다.
  final List<String> donePhotoUrls;

  /// i번째 달성 사진. 주소가 있으면 사진으로, 없으면(가짜) 색 칸으로 그린다.
  ImageProvider? donePhotoImage(int index) =>
      index < donePhotoUrls.length ? NetworkImage(donePhotoUrls[index]) : null;

  bool get done => doneAt != null;

  String get whenLabel => whenNote ?? when.label;

  BucketItem copyWith({
    String? title,
    List<String>? withIds,
    BucketWhen? when,
    List<String>? meTooIds,
    List<BucketComment>? comments,
    DateTime? doneAt,
    String? doneNote,
    List<int>? donePhotoSeeds,
  }) {
    return BucketItem(
      id: id,
      title: title ?? this.title,
      proposerId: proposerId,
      proposedAt: proposedAt,
      withIds: withIds ?? this.withIds,
      when: when ?? this.when,
      whenNote: when == null ? whenNote : null,
      meTooIds: meTooIds ?? this.meTooIds,
      comments: comments ?? this.comments,
      doneAt: doneAt ?? this.doneAt,
      doneNote: doneNote ?? this.doneNote,
      donePhotoSeeds: donePhotoSeeds ?? this.donePhotoSeeds,
      donePhotoUrls: donePhotoUrls,
    );
  }
}

/// 버킷 올리기와 고치기 화면의 입력값.
class BucketDraft {
  const BucketDraft({
    required this.title,
    required this.withIds,
    required this.when,
  });

  final String title;
  final List<String> withIds;
  final BucketWhen when;
}
