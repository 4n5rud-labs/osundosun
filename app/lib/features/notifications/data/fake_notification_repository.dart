import '../../../core/data/fake_latency.dart';
import '../../family/data/fake_family_repository.dart';
import 'notification_models.dart';
import 'notification_repository.dart';

/// 서버 연결 전까지 쓰는 메모리 속 가짜 NotificationRepository. 화면 테스트(screens_smoke_test)와 개발 중 화면 확인에 쓴다.
/// 모든 메서드는 fakeLatency로 짧게 기다려 실제 네트워크처럼 불러오는 중 화면이 보이게 한다. 앱을 끄면 바뀐 내용은 사라진다.
/// API 구현이 생기면 notifications의 *_providers.dart에서 이 클래스 대신 그것을 돌려주고, 이 파일은 테스트용으로 남긴다.
class FakeNotificationRepository implements NotificationRepository {
  bool _read = false;
  NotificationSettings _settings = const NotificationSettings();

  List<AppNotification> get _items => [
    AppNotification(
      id: 'n1',
      kind: NotificationKind.newMember,
      title: '박순자 님이 들어왔어요. 뭐라고 부를까요?',
      detail: '방금 들어왔어요. 호칭을 정해 주세요',
      unread: !_read,
      dayGroup: '오늘',
      actorId: FakeFamilyRepository.momId,
    ),
    AppNotification(
      id: 'n2',
      kind: NotificationKind.pickResult,
      title: '오늘의 한 명 결과가 열렸어요',
      detail: '5분 전, 제일 감성적인 사람은?',
      unread: !_read,
      dayGroup: '오늘',
      targetId: '2026-10-26',
    ),
    AppNotification(
      id: 'n3',
      kind: NotificationKind.status,
      title: '아빠가 상태를 바꿨어요',
      detail: '병원 가는 중, "정기검진이라 걱정 마"',
      unread: !_read,
      dayGroup: '오늘',
      actorId: FakeFamilyRepository.dadId,
    ),
    const AppNotification(
      id: 'n4',
      kind: NotificationKind.photo,
      title: '동생이 오늘의 한 장을 골랐어요',
      detail: '20분 전',
      unread: false,
      dayGroup: '오늘',
      actorId: FakeFamilyRepository.sisterId,
      targetId: 'p2',
    ),
    const AppNotification(
      id: 'n5',
      kind: NotificationKind.poll,
      title: '아빠가 "설에 뭐 해 먹을까?"에 투표했어요',
      detail: '1시간 전, 갈비찜을 골랐어요',
      unread: false,
      dayGroup: '오늘',
      actorId: FakeFamilyRepository.dadId,
      targetId: 'poll-seol',
    ),
    const AppNotification(
      id: 'n6',
      kind: NotificationKind.anniversary,
      title: '아빠 생신이 3일 남았어요',
      detail: '어제, 위시리스트 4개',
      unread: false,
      dayGroup: '어제',
      actorId: FakeFamilyRepository.dadId,
    ),
  ];

  @override
  Future<NotificationPage> inbox({String? cursor}) =>
      fakeLatency(() => NotificationPage(items: _items));

  @override
  Future<bool> hasUnread() => fakeLatency(() => !_read);

  @override
  Future<void> markAllRead() => fakeLatency(() => _read = true);

  @override
  Future<NotificationSettings> settings() => fakeLatency(() => _settings);

  @override
  Future<NotificationSettings> saveSettings(NotificationSettings settings) =>
      fakeLatency(() => _settings = settings);
}
