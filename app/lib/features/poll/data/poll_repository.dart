import 'poll_models.dart';

/// 가족 투표의 경계. 서버는 /families/{id}/polls.
abstract interface class PollRepository {
  /// GET .../polls.
  Future<List<Poll>> polls();

  /// GET .../polls/{id}. 마감이 지났으면 서버가 closed로 돌려준다.
  Future<Poll> poll(String id);

  /// POST .../polls.
  Future<Poll> create(PollDraft draft);

  /// 내 표를 [optionIds]로 바꾼다. 빈 집합이면 표를 거둔다.
  Future<Poll> vote(String pollId, Set<String> optionIds);

  /// POST .../polls/{id}/options. 만든 사람이 허용했을 때만 가족도 더할 수 있다.
  Future<Poll> addOption(String pollId, String label);

  /// 아직 안 한 가족에게 알림을 보낸다.
  Future<void> nudge(String pollId);

  /// 만든 사람이 끝낸다. POST .../polls/{id}/close.
  Future<Poll> close(String pollId);

  /// 만든 사람이 결과를 정한다. 아직 받는 중이면 끝내고 정한다.
  Future<Poll> decide(String pollId, String optionId);

  /// 만든 사람만 지운다.
  Future<void> delete(String pollId);
}
