package com.osondoson.server.domain.steps;

import com.osondoson.server.domain.family.FamilyAccess;
import com.osondoson.server.domain.family.FamilyService;
import com.osondoson.server.domain.family.entity.Family;
import com.osondoson.server.domain.steps.dto.StepSettingsRequest;
import com.osondoson.server.domain.steps.dto.StepSettingsResponse;
import com.osondoson.server.domain.steps.dto.StepsTodayResponse;
import com.osondoson.server.domain.steps.dto.StepsWeekResponse;
import com.osondoson.server.domain.steps.dto.UploadStepsRequest;
import com.osondoson.server.domain.steps.entity.FamilyStepGoal;
import com.osondoson.server.domain.steps.entity.StepDaily;
import com.osondoson.server.domain.steps.entity.StepPreference;
import com.osondoson.server.domain.steps.repository.FamilyStepGoalRepository;
import com.osondoson.server.domain.steps.repository.StepDailyRepository;
import com.osondoson.server.domain.steps.repository.StepPreferenceRepository;
import com.osondoson.server.global.error.CustomException;
import java.time.Clock;
import java.time.DayOfWeek;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.temporal.TemporalAdjusters;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 함께 걷기. 걸음은 사람마다 하루 한 줄로 저장하고, 가족 화면은 "나누기를 켠 지금 구성원"의 걸음만 더한다.
 * 가족마다 따로 저장하지 않는 이유: 같은 걸음을 본가와 처가에 두 번 올리면 기록이 어긋날 수 있다.
 */
@Service
@RequiredArgsConstructor
public class StepsService {

  private static final int UPLOAD_DAYS_BACK = 7;

  private final StepDailyRepository stepDailyRepository;
  private final FamilyStepGoalRepository familyStepGoalRepository;
  private final StepPreferenceRepository stepPreferenceRepository;
  private final FamilyAccess familyAccess;
  private final FamilyService familyService;
  private final Clock clock;

  /**
   * PUT /api/v1/me/steps에서 부른다. 앱은 Health Connect에서 읽은 최근 며칠치를 보낸다(놓친 날을 채우려고).
   * 범위 밖 날짜(내일 너머, 7일보다 전)는 STEP_DAY_INVALID로 막는다. 기준 시간대를 기본 시간대로 두는 이유:
   * 사람에 붙은 기록이라 가족 시간대를 고를 수 없고, 하루 여유를 두면 해외 가족도 대부분 들어온다.
   */
  @Transactional
  public void upload(UUID userId, UploadStepsRequest request) {
    Instant now = Instant.now(clock);
    LocalDate today = LocalDate.ofInstant(now, ZoneId.of(Family.DEFAULT_TIMEZONE));
    for (UploadStepsRequest.Day day : request.days()) {
      if (day.day().isAfter(today.plusDays(1)) || day.day().isBefore(today.minusDays(UPLOAD_DAYS_BACK))) {
        throw new CustomException(StepsErrorCode.STEP_DAY_INVALID);
      }
    }
    for (UploadStepsRequest.Day day : request.days()) {
      stepDailyRepository.upsert(userId, day.day(), day.steps(), now);
    }
  }

  /** StepsController.getToday가 부른다. 오늘은 가족 시간대로 정한다. 여정은 가족을 만든 날부터 모은 걸음으로 계산한다. */
  @Transactional(readOnly = true)
  public StepsTodayResponse getToday(UUID familyId, UUID userId) {
    familyAccess.requireActiveMember(familyId, userId);
    Family family = familyService.findFamily(familyId);
    LocalDate today = today(family);
    List<UUID> sharers = sharingMemberIds(familyId);
    Map<UUID, Integer> todaySteps = stepDailyRepository.findAllByUserIdInAndDayBetween(sharers, today, today)
        .stream()
        .collect(Collectors.toMap(StepDaily::getUserId, StepDaily::getSteps));
    List<StepsTodayResponse.Member> members = sharers.stream()
        .map(memberId -> new StepsTodayResponse.Member(memberId, todaySteps.getOrDefault(memberId, 0)))
        .toList();
    long total = members.stream().mapToLong(StepsTodayResponse.Member::steps).sum();
    LocalDate since = LocalDate.ofInstant(family.getCreatedAt(), ZoneId.of(family.getTimezone()));
    Journey.Position position = Journey.at(sharers.isEmpty() ? 0 : stepDailyRepository.sumSince(sharers, since));
    return new StepsTodayResponse(
        today,
        goalOf(familyId),
        total,
        members,
        new StepsTodayResponse.Journey(position.from(), position.to(), position.ratio()));
  }

  /** StepsController.getWeek가 부른다. 기록이 없는 날도 0으로 넣어 늘 7칸을 돌려준다(앱이 빈 칸을 계산하지 않게). */
  @Transactional(readOnly = true)
  public StepsWeekResponse getWeek(UUID familyId, UUID userId) {
    familyAccess.requireActiveMember(familyId, userId);
    LocalDate monday = today(familyService.findFamily(familyId))
        .with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
    LocalDate sunday = monday.plusDays(6);
    int goal = goalOf(familyId);
    Map<LocalDate, Long> totals = stepDailyRepository
        .findAllByUserIdInAndDayBetween(sharingMemberIds(familyId), monday, sunday)
        .stream()
        .collect(Collectors.groupingBy(StepDaily::getDay, Collectors.summingLong(StepDaily::getSteps)));
    List<StepsWeekResponse.Day> days = IntStream.range(0, 7)
        .mapToObj(monday::plusDays)
        .map(day -> {
          long total = totals.getOrDefault(day, 0L);
          return new StepsWeekResponse.Day(day, total, total >= goal);
        })
        .toList();
    return new StepsWeekResponse(goal, days);
  }

  /** StepsController.getSettings가 부른다. 설정 줄이 없으면 기본값(나누기 켬, 목표 알림 켬, 저녁 요약 끔). */
  @Transactional(readOnly = true)
  public StepSettingsResponse getSettings(UUID familyId, UUID userId) {
    familyAccess.requireActiveMember(familyId, userId);
    StepPreference preference = preferenceOf(familyId, userId);
    return new StepSettingsResponse(
        goalOf(familyId),
        preference.isShareSteps(),
        preference.isNotifyGoal(),
        preference.isEveningSummary());
  }

  /** StepsController.updateSettings가 부른다. 목표는 가족 공용이라 누가 바꿨는지 남긴다. */
  @Transactional
  public StepSettingsResponse updateSettings(UUID familyId, UUID userId, StepSettingsRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    Instant now = Instant.now(clock);
    FamilyStepGoal goal = familyStepGoalRepository.findById(familyId)
        .orElseGet(() -> FamilyStepGoal.of(familyId));
    goal.change(request.goal(), userId, now);
    familyStepGoalRepository.save(goal);
    StepPreference preference = preferenceOf(familyId, userId);
    preference.change(request.shareMine(), request.notifyGoal(), request.eveningSummary());
    stepPreferenceRepository.save(preference);
    return new StepSettingsResponse(
        request.goal(), request.shareMine(), request.notifyGoal(), request.eveningSummary());
  }

  private LocalDate today(Family family) {
    return LocalDate.ofInstant(Instant.now(clock), ZoneId.of(family.getTimezone()));
  }

  /** 가족 목표. 정한 적이 없으면 기본 40,000걸음. */
  private int goalOf(UUID familyId) {
    return familyStepGoalRepository.findById(familyId)
        .map(FamilyStepGoal::getGoal)
        .orElse(FamilyStepGoal.DEFAULT_GOAL);
  }

  /** 내 설정. 줄이 없으면 저장하지 않은 기본값 객체를 돌려준다(읽기만 하는 화면에서 줄을 만들지 않으려고). */
  private StepPreference preferenceOf(UUID familyId, UUID userId) {
    return stepPreferenceRepository.findByFamilyIdAndUserId(familyId, userId)
        .orElseGet(() -> StepPreference.defaults(familyId, userId));
  }

  /** 지금 구성원 중 걸음 나누기를 끄지 않은 사람. 줄이 없으면 켠 것으로 본다. */
  private List<UUID> sharingMemberIds(UUID familyId) {
    Set<UUID> optedOut = stepPreferenceRepository.findAllByFamilyId(familyId)
        .stream()
        .filter(preference -> !preference.isShareSteps())
        .map(StepPreference::getUserId)
        .collect(Collectors.toSet());
    return familyAccess.activeMemberIds(familyId)
        .stream()
        .filter(memberId -> !optedOut.contains(memberId))
        .toList();
  }
}
