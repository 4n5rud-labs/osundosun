import '../../../core/data/app_failure.dart';
import '../../../core/data/fake_latency.dart';
import '../../family/data/fake_family_repository.dart';
import 'poll_models.dart';
import 'poll_repository.dart';

const _mom = FakeFamilyRepository.momId;
const _dad = FakeFamilyRepository.dadId;
const _me = FakeFamilyRepository.meId;
const _sister = FakeFamilyRepository.sisterId;
const _everyone = [_mom, _dad, _me, _sister];

/// 서버 연결 전까지 쓰는 메모리 속 가짜 PollRepository. 화면 테스트(screens_smoke_test)와 개발 중 화면 확인에 쓴다.
/// 모든 메서드는 fakeLatency로 짧게 기다려 실제 네트워크처럼 불러오는 중 화면이 보이게 한다. 앱을 끄면 바뀐 내용은 사라진다.
/// API 구현이 생기면 poll의 *_providers.dart에서 이 클래스 대신 그것을 돌려주고, 이 파일은 테스트용으로 남긴다.
class FakePollRepository implements PollRepository {
  FakePollRepository() {
    final now = DateTime.now();
    _polls.addAll([
      Poll(
        id: 'poll-dinner',
        question: '설날 저녁은 뭐 먹을까?',
        multiple: true,
        allowAdd: true,
        createdById: _mom,
        memberIds: _everyone,
        deadline: DateTime(now.year, now.month, now.day + 2),
        options: const [
          PollOption(id: 'o1', label: '갈비찜', voterIds: [_mom, _dad]),
          PollOption(id: 'o2', label: '회', voterIds: [_sister]),
          PollOption(id: 'o3', label: '샤브샤브', voterIds: [_dad]),
          PollOption(
            id: 'o4',
            label: '집 앞 중국집',
            voterIds: [],
            addedById: _sister,
          ),
        ],
      ),
      Poll(
        id: 'poll-trip',
        question: '여름휴가는 어디로?',
        multiple: false,
        allowAdd: true,
        createdById: _me,
        memberIds: _everyone,
        deadline: DateTime(now.year, now.month, now.day + 6),
        options: const [
          PollOption(id: 't1', label: '제주도', voterIds: [_me, _mom]),
          PollOption(id: 't2', label: '강릉', voterIds: []),
          PollOption(id: 't3', label: '부산', voterIds: [_dad]),
        ],
      ),
      const Poll(
        id: 'poll-color',
        question: '거실 커튼 색',
        multiple: false,
        allowAdd: false,
        createdById: _dad,
        memberIds: _everyone,
        closed: true,
        options: [
          PollOption(id: 'c1', label: '연베이지', voterIds: [_mom, _me, _sister]),
          PollOption(id: 'c2', label: '하늘색', voterIds: [_dad]),
        ],
      ),
    ]);
  }

  final _polls = <Poll>[];
  var _seq = 0;

  @override
  Future<List<Poll>> polls() => fakeLatency(() => [..._polls]);

  @override
  Future<Poll> poll(String id) => fakeLatency(() => _find(id));

  @override
  Future<Poll> create(PollDraft draft) => fakeLatency(() {
    final id = 'poll-new-${_seq++}';
    final poll = Poll(
      id: id,
      question: draft.question,
      multiple: draft.multiple,
      allowAdd: draft.allowAdd,
      createdById: _me,
      memberIds: _everyone,
      deadline: draft.deadline,
      options: [
        for (final (index, label) in draft.options.indexed)
          PollOption(id: '$id-$index', label: label, voterIds: const []),
      ],
    );
    _polls.insert(0, poll);
    return poll;
  });

  @override
  Future<Poll> vote(String pollId, Set<String> optionIds) => fakeLatency(() {
    final poll = _find(pollId);
    final options = poll.options.map((option) {
      final others = option.voterIds.where((id) => id != _me);
      return PollOption(
        id: option.id,
        label: option.label,
        addedById: option.addedById,
        voterIds: [...others, if (optionIds.contains(option.id)) _me],
      );
    }).toList();
    return _replace(poll, options: options);
  });

  @override
  Future<Poll> addOption(String pollId, String label) => fakeLatency(() {
    final poll = _find(pollId);
    final option = PollOption(
      id: '$pollId-add-${_seq++}',
      label: label,
      voterIds: const [],
      addedById: _me,
    );
    return _replace(poll, options: [...poll.options, option]);
  });

  @override
  Future<void> nudge(String pollId) => fakeLatency(() {});

  @override
  Future<Poll> close(String pollId) =>
      fakeLatency(() => _replace(_find(pollId), closed: true));

  @override
  Future<Poll> decide(String pollId, String optionId) => fakeLatency(
    () => _replace(_find(pollId), closed: true, decidedOptionId: optionId),
  );

  @override
  Future<void> delete(String pollId) =>
      fakeLatency(() => _polls.removeWhere((poll) => poll.id == pollId));

  Poll _find(String id) {
    final found = _polls.where((poll) => poll.id == id).firstOrNull;
    if (found == null) {
      throw const GoneFailure(what: GoneWhat.poll);
    }
    return found;
  }

  Poll _replace(
    Poll poll, {
    List<PollOption>? options,
    bool? closed,
    String? decidedOptionId,
  }) {
    final next = Poll(
      id: poll.id,
      question: poll.question,
      multiple: poll.multiple,
      allowAdd: poll.allowAdd,
      createdById: poll.createdById,
      memberIds: poll.memberIds,
      deadline: poll.deadline,
      options: options ?? poll.options,
      closed: closed ?? poll.closed,
      decidedOptionId: decidedOptionId ?? poll.decidedOptionId,
    );
    _polls[_polls.indexWhere((item) => item.id == poll.id)] = next;
    return next;
  }
}
