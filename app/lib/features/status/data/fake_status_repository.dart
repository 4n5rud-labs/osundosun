import '../../../core/data/fake_latency.dart';
import '../../family/data/fake_family_repository.dart';
import 'status_models.dart';
import 'status_repository.dart';

/// 서버 연결 전까지 쓰는 메모리 속 가짜 StatusRepository. 화면 테스트(screens_smoke_test)와 개발 중 화면 확인에 쓴다.
/// 모든 메서드는 fakeLatency로 짧게 기다려 실제 네트워크처럼 불러오는 중 화면이 보이게 한다. 앱을 끄면 바뀐 내용은 사라진다.
/// API 구현이 생기면 status의 *_providers.dart에서 이 클래스 대신 그것을 돌려주고, 이 파일은 테스트용으로 남긴다.
class FakeStatusRepository implements StatusRepository {
  MemberStatus _mine = const MemberStatus(
    memberId: FakeFamilyRepository.meId,
    options: [StatusOption.working, StatusOption.tired, StatusOption.callOk],
    updatedLabel: '방금',
    note: '야근이라 9시 넘어서 전화할게',
  );

  final List<MemberStatus> _others = const [
    MemberStatus(
      memberId: FakeFamilyRepository.momId,
      options: [StatusOption.fine, StatusOption.exercising],
      updatedLabel: '8:30',
      note: '공원 두 바퀴 돌았다',
    ),
    MemberStatus(
      memberId: FakeFamilyRepository.dadId,
      options: [StatusOption.hospital],
      updatedLabel: '9:10',
      note: '정기검진이라 걱정 마',
      quickReplies: ['괜찮아요?', '결과 알려줘요'],
    ),
    MemberStatus(
      memberId: FakeFamilyRepository.sisterId,
      options: [StatusOption.studying, StatusOption.tired],
      updatedLabel: '7:50',
      note: '시험 D-3',
    ),
  ];

  @override
  Future<List<MemberStatus>> familyStatuses() =>
      fakeLatency(() => [_mine, ..._others]);

  @override
  Future<MemberStatus> updateMyStatus({
    required List<StatusOption> options,
    required StatusDuration duration,
    String? note,
  }) => fakeLatency(() {
    _mine = MemberStatus(
      memberId: FakeFamilyRepository.meId,
      options: options,
      updatedLabel: '방금',
      note: (note == null || note.trim().isEmpty) ? null : note.trim(),
      duration: duration,
    );
    return _mine;
  });

  @override
  Future<void> sendHeart(String memberId) => fakeLatency(() {});

  @override
  Future<void> sendQuickReply(String memberId, String text) =>
      fakeLatency(() {});
}
