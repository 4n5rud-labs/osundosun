import 'status_models.dart';

/// 상태의 경계. 서버는 /me/status와 /families/{id}/statuses.
abstract interface class StatusRepository {
  /// 나를 포함한 가족 모두의 지금 상태. 나는 맨 앞.
  Future<List<MemberStatus>> familyStatuses();

  /// PUT /me/status. 상태는 사람에 붙어 내가 속한 모든 가족에 같이 보인다.
  Future<MemberStatus> updateMyStatus({
    required List<StatusOption> options,
    required StatusDuration duration,
    String? note,
  });

  /// POST .../statuses/{memberId}/heart.
  Future<void> sendHeart(String memberId);

  /// 한마디. POST .../statuses/{memberId}/reply.
  Future<void> sendQuickReply(String memberId, String text);
}
