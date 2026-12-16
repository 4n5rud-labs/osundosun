import '../../../core/data/fake_latency.dart';
import '../../family/data/fake_family_repository.dart';
import 'steps_models.dart';
import 'steps_repository.dart';

/// 서버 연결 전까지 쓰는 메모리 속 가짜 StepsRepository. 화면 테스트(screens_smoke_test)와 개발 중 화면 확인에 쓴다.
/// 모든 메서드는 fakeLatency로 짧게 기다려 실제 네트워크처럼 불러오는 중 화면이 보이게 한다. 앱을 끄면 바뀐 내용은 사라진다.
/// API 구현이 생기면 steps의 *_providers.dart에서 이 클래스 대신 그것을 돌려주고, 이 파일은 테스트용으로 남긴다.
class FakeStepsRepository implements StepsRepository {
  StepSettings _settings = const StepSettings(
    goal: 40000,
    shareMine: true,
    notifyGoal: true,
    eveningSummary: false,
  );

  @override
  Future<StepsToday> today() => fakeLatency(
    () => StepsToday(
      goal: _settings.goal,
      byMember: {
        FakeFamilyRepository.momId: 8240,
        FakeFamilyRepository.dadId: 11520,
        if (_settings.shareMine) FakeFamilyRepository.meId: 4310,
        FakeFamilyRepository.sisterId: 6890,
      },
      journey: const Journey(from: '서울', to: '대전', ratio: 0.62),
    ),
  );

  @override
  Future<List<WeekDay>> thisWeek() => fakeLatency(
    () => const [
      WeekDay(label: '월', total: 41200, reached: true),
      WeekDay(label: '화', total: 33800, reached: false),
      WeekDay(label: '수', total: 36500, reached: false),
      WeekDay(label: '목', total: 44100, reached: true),
      WeekDay(label: '금', total: 30960, reached: false),
      WeekDay(label: '토', total: 0, reached: false),
      WeekDay(label: '일', total: 0, reached: false),
    ],
  );

  @override
  Future<StepSettings> settings() => fakeLatency(() => _settings);

  @override
  Future<StepSettings> saveSettings(StepSettings value) =>
      fakeLatency(() => _settings = value);
}
