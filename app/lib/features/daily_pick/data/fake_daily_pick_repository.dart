import '../../../core/data/app_failure.dart';
import '../../../core/data/fake_latency.dart';
import '../../family/data/fake_family_repository.dart';
import 'daily_pick_models.dart';
import 'daily_pick_repository.dart';

/// 서버 연결 전까지 쓰는 메모리 속 가짜 DailyPickRepository. 화면 테스트(screens_smoke_test)와 개발 중 화면 확인에 쓴다.
/// 모든 메서드는 fakeLatency로 짧게 기다려 실제 네트워크처럼 불러오는 중 화면이 보이게 한다. 앱을 끄면 바뀐 내용은 사라진다.
/// API 구현이 생기면 daily_pick의 *_providers.dart에서 이 클래스 대신 그것을 돌려주고, 이 파일은 테스트용으로 남긴다.
class FakeDailyPickRepository implements DailyPickRepository {
  static const _mom = FakeFamilyRepository.momId;
  static const _dad = FakeFamilyRepository.dadId;
  static const _me = FakeFamilyRepository.meId;
  static const _sister = FakeFamilyRepository.sisterId;

  static const _todayKey = '2026-10-26';

  DailyPick _today = const DailyPick(
    dateKey: _todayKey,
    dateLabel: '10월 26일',
    question: '우리 가족 중\n제일 감성적인 사람은?',
    pickedCount: 2,
    totalCount: 4,
  );

  final _history = const [
    PickHistoryEntry(
      dateKey: '2026-10-25',
      dateLabel: '10월 25일',
      question: '라면을 제일 맛있게 끓이는 사람은?',
      winnerId: _mom,
      votes: 2,
    ),
    PickHistoryEntry(
      dateKey: '2026-10-24',
      dateLabel: '10월 24일',
      question: '여행 가면 제일 먼저 지치는 사람은?',
      winnerId: _sister,
      votes: 3,
    ),
    PickHistoryEntry(
      dateKey: '2026-10-23',
      dateLabel: '10월 23일',
      question: '몰래 간식 제일 많이 먹는 사람은?',
      winnerId: _dad,
      votes: 4,
    ),
    PickHistoryEntry(
      dateKey: '2026-10-22',
      dateLabel: '10월 22일',
      question: '노래방에서 제일 오래 붙잡는 사람은?',
      winnerId: _me,
      votes: 2,
    ),
    PickHistoryEntry(
      dateKey: '2026-10-21',
      dateLabel: '10월 21일',
      question: '제일 일찍 일어나는 사람은?',
      winnerId: _mom,
      votes: 4,
    ),
  ];

  @override
  Future<DailyPick> today() => fakeLatency(() => _today);

  @override
  Future<DailyPick> vote({required String memberId, String? reason}) =>
      fakeLatency(() {
        _today = DailyPick(
          dateKey: _today.dateKey,
          dateLabel: _today.dateLabel,
          question: _today.question,
          pickedCount: _today.pickedCount + 1,
          totalCount: _today.totalCount,
          myPickId: memberId,
          winnerId: _dad,
          winnerVotes: 3,
          reasonCount: 3,
        );
        return _today;
      });

  @override
  Future<PickResult> result(String dateKey) => fakeLatency(() {
    if (dateKey == _todayKey) {
      return const PickResult(
        dateKey: _todayKey,
        question: '제일 감성적인 사람은?',
        votes: [
          PickVote(memberId: _dad, voterIds: [_mom, _sister, _me]),
          PickVote(memberId: _mom, voterIds: [_dad]),
          PickVote(memberId: _me, voterIds: []),
          PickVote(memberId: _sister, voterIds: []),
        ],
        reasons: [
          PickReason(voterId: _mom, text: '드라마 보다가 맨날 우심'),
          PickReason(voterId: _sister, text: '내 졸업식 때 제일 먼저 울었음'),
          PickReason(voterId: _dad, text: '엄마지 무슨 소리야'),
        ],
        totalCount: 4,
        winnerMonthCount: 4,
      );
    }

    final entry = _history.where((item) => item.dateKey == dateKey).firstOrNull;
    if (entry == null) {
      throw const GoneFailure();
    }
    final others = [
      _mom,
      _dad,
      _me,
      _sister,
    ].where((id) => id != entry.winnerId).toList();
    return PickResult(
      dateKey: entry.dateKey,
      question: entry.question,
      votes: [
        PickVote(
          memberId: entry.winnerId,
          voterIds: others.take(entry.votes).toList(),
        ),
        for (final id in others) PickVote(memberId: id, voterIds: const []),
      ],
      reasons: const [],
      totalCount: 4,
      winnerMonthCount: 2,
    );
  });

  @override
  Future<PickHistory> history() => fakeLatency(
    () => PickHistory(
      monthLabel: '10월',
      days: 10,
      countsByMember: const {_dad: 4, _mom: 3, _sister: 2, _me: 1},
      entries: [
        const PickHistoryEntry(
          dateKey: _todayKey,
          dateLabel: '10월 26일',
          question: '제일 감성적인 사람은?',
          winnerId: _dad,
          votes: 3,
        ),
        ..._history,
      ],
    ),
  );
}
