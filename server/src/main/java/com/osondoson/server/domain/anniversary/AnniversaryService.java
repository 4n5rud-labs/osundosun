package com.osondoson.server.domain.anniversary;

import com.osondoson.server.domain.anniversary.dto.AnniversaryListResponse;
import com.osondoson.server.domain.anniversary.dto.AnniversaryOccurrencesResponse;
import com.osondoson.server.domain.anniversary.dto.AnniversaryRequest;
import com.osondoson.server.domain.anniversary.dto.AnniversaryResponse;
import com.osondoson.server.domain.anniversary.dto.AnniversarySettingsRequest;
import com.osondoson.server.domain.anniversary.dto.AnniversarySettingsResponse;
import com.osondoson.server.domain.anniversary.entity.Anniversary;
import com.osondoson.server.domain.anniversary.entity.AnniversaryKind;
import com.osondoson.server.domain.anniversary.entity.AnniversaryMember;
import com.osondoson.server.domain.anniversary.entity.AnniversaryPreference;
import com.osondoson.server.domain.anniversary.repository.AnniversaryMemberRepository;
import com.osondoson.server.domain.anniversary.repository.AnniversaryPreferenceRepository;
import com.osondoson.server.domain.anniversary.repository.AnniversaryRepository;
import com.osondoson.server.domain.family.FamilyAccess;
import com.osondoson.server.domain.family.FamilyService;
import com.osondoson.server.domain.family.entity.Family;
import com.osondoson.server.global.error.CustomException;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.Month;
import java.time.YearMonth;
import java.time.ZoneId;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * 가족 기념일. 날짜는 월과 일만 저장하고(음력이면 음력 월일), 양력 날짜는 볼 때마다 계산한다.
 * 해마다 양력 날짜를 저장해 두지 않는 이유: 음력 기념일은 해마다 날짜가 바뀌어서, 저장하면 매년 갱신 작업이 필요하다.
 */
@Service
@RequiredArgsConstructor
public class AnniversaryService {

  private static final int LUNAR_MAX_DAY = 30;

  private final AnniversaryRepository anniversaryRepository;
  private final AnniversaryMemberRepository anniversaryMemberRepository;
  private final AnniversaryPreferenceRepository anniversaryPreferenceRepository;
  private final FamilyAccess familyAccess;
  private final FamilyService familyService;
  private final Clock clock;

  /** 기념일 목록. 오늘(가족 시간대)부터 가까운 순서로 돌려준다. */
  @Transactional(readOnly = true)
  public AnniversaryListResponse getUpcoming(UUID familyId, UUID userId) {
    familyAccess.requireActiveMember(familyId, userId);
    LocalDate today = today(familyId);
    List<Anniversary> anniversaries = anniversaryRepository.findAllByFamilyId(familyId);
    Map<UUID, List<UUID>> members = membersOf(anniversaries);
    List<AnniversaryResponse> responses = anniversaries.stream()
        .map(anniversary -> toResponse(anniversary, members.getOrDefault(anniversary.getId(), List.of()), today))
        .sorted(Comparator.comparing(AnniversaryResponse::nextDate))
        .toList();
    return new AnniversaryListResponse(responses);
  }

  /** 기념일 하나(고치기 화면). */
  @Transactional(readOnly = true)
  public AnniversaryResponse getAnniversary(UUID familyId, UUID userId, UUID anniversaryId) {
    familyAccess.requireActiveMember(familyId, userId);
    Anniversary anniversary = findAnniversary(familyId, anniversaryId);
    return toResponse(anniversary, membersOf(List.of(anniversary)).getOrDefault(anniversaryId, List.of()),
        today(familyId));
  }

  /**
   * 캘린더 한 달 칸에 그릴 기념일. 음력 기념일은 해에 따라 그달에 안 올 수도 있고, 앞뒤 해의 날짜가 그달에 올 수도 있어서
   * 앞뒤 해까지 계산한 뒤 그달 것만 남긴다.
   */
  @Transactional(readOnly = true)
  public AnniversaryOccurrencesResponse getOccurrences(UUID familyId, UUID userId, YearMonth month) {
    familyAccess.requireActiveMember(familyId, userId);
    List<Anniversary> anniversaries = anniversaryRepository.findAllByFamilyId(familyId);
    Map<UUID, List<UUID>> members = membersOf(anniversaries);
    List<AnniversaryOccurrencesResponse.Item> items = anniversaries.stream()
        .flatMap(anniversary -> occurrencesAround(anniversary, month.getYear())
            .filter(date -> YearMonth.from(date).equals(month))
            .distinct()
            .map(date -> new AnniversaryOccurrencesResponse.Item(
                anniversary.getId(),
                anniversary.getTitle(),
                date,
                wishOwnerOf(anniversary, members.getOrDefault(anniversary.getId(), List.of())))))
        .sorted(Comparator.comparing(AnniversaryOccurrencesResponse.Item::date))
        .toList();
    return new AnniversaryOccurrencesResponse(items);
  }

  /** 기념일을 만든다. 날짜가 그 달에 없는 날(양력 4월 31일, 음력 31일)이면 ANNIVERSARY_DATE_INVALID. */
  @Transactional
  public AnniversaryResponse create(UUID familyId, UUID userId, AnniversaryRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    validateDate(request);
    List<UUID> memberIds = requireActiveMembers(familyId, request.memberIds());
    Instant now = Instant.now(clock);
    Anniversary anniversary = Anniversary.create(familyId, userId, now);
    apply(anniversary, request, now);
    anniversaryRepository.save(anniversary);
    saveMembers(anniversary.getId(), memberIds);
    return toResponse(anniversary, memberIds, today(familyId));
  }

  /** 기념일은 가족 누구나 고친다. 주인공은 지우고 다시 넣는다. */
  @Transactional
  public AnniversaryResponse update(UUID familyId, UUID userId, UUID anniversaryId, AnniversaryRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    validateDate(request);
    List<UUID> memberIds = requireActiveMembers(familyId, request.memberIds());
    Anniversary anniversary = findAnniversary(familyId, anniversaryId);
    apply(anniversary, request, Instant.now(clock));
    anniversaryRepository.saveAndFlush(anniversary);
    anniversaryMemberRepository.deleteAllByAnniversaryId(anniversaryId);
    saveMembers(anniversaryId, memberIds);
    return toResponse(anniversary, memberIds, today(familyId));
  }

  /** 기념일은 가족 누구나 지운다. 주인공 줄은 ON DELETE CASCADE로 같이 지워진다. */
  @Transactional
  public void delete(UUID familyId, UUID userId, UUID anniversaryId) {
    familyAccess.requireActiveMember(familyId, userId);
    anniversaryRepository.delete(findAnniversary(familyId, anniversaryId));
  }

  /** 내 기념일 알림 설정. */
  @Transactional(readOnly = true)
  public AnniversarySettingsResponse getSettings(UUID familyId, UUID userId) {
    familyAccess.requireActiveMember(familyId, userId);
    return new AnniversarySettingsResponse(preferenceOf(familyId, userId).isRemindWeekBefore(), true);
  }

  /** 내 기념일 알림 설정을 바꾼다. */
  @Transactional
  public AnniversarySettingsResponse updateSettings(
      UUID familyId, UUID userId, AnniversarySettingsRequest request) {
    familyAccess.requireActiveMember(familyId, userId);
    AnniversaryPreference preference = preferenceOf(familyId, userId);
    preference.change(request.remindWeekBefore());
    anniversaryPreferenceRepository.save(preference);
    return new AnniversarySettingsResponse(request.remindWeekBefore(), true);
  }

  /** 오늘이나 그 뒤로 가장 가까운 양력 날짜. 목록 정렬과 AnniversaryReminderJob(당일, 일주일 전 판단)가 쓴다. */
  LocalDate nextDate(Anniversary anniversary, LocalDate today) {
    return occurrencesAround(anniversary, today.getYear())
        .filter(date -> !date.isBefore(today))
        .min(Comparator.naturalOrder())
        .orElseThrow();
  }

  /**
   * year 앞뒤로 기념일이 오는 양력 날짜들. 음력 섣달 날짜는 다음 해 1월에 오고,
   * 음력 정월은 양력 1월이나 2월에 와서, 앞뒤 해를 함께 본다.
   */
  private static Stream<LocalDate> occurrencesAround(Anniversary anniversary, int year) {
    return IntStream.rangeClosed(year - 1, year + 2)
        .mapToObj(candidateYear -> dateIn(anniversary, candidateYear));
  }

  /** 그해의 양력 날짜. 음력이면 LunarDates로 바꾼다. */
  private static LocalDate dateIn(Anniversary anniversary, int year) {
    if (anniversary.isLunar()) {
      return LunarDates.toSolar(year, anniversary.getMonth(), anniversary.getDay());
    }
    // 2월 29일은 평년에 2월 28일로 지낸다.
    YearMonth yearMonth = YearMonth.of(year, anniversary.getMonth());
    return yearMonth.atDay(Math.min(anniversary.getDay(), yearMonth.lengthOfMonth()));
  }

  /** 그 달에 있을 수 있는 날인지. 양력 2월 29일은 받는다(평년에는 28일로 지낸다). 음력은 달마다 29일이나 30일이라 30일까지 받는다. */
  private static void validateDate(AnniversaryRequest request) {
    int maxDay = request.lunar() ? LUNAR_MAX_DAY : Month.of(request.month()).maxLength();
    if (request.day() > maxDay) {
      throw new CustomException(AnniversaryErrorCode.ANNIVERSARY_DATE_INVALID);
    }
  }

  private static void apply(Anniversary anniversary, AnniversaryRequest request, Instant now) {
    anniversary.update(
        request.title().strip(),
        request.kind(),
        request.month(),
        request.day(),
        request.lunar(),
        request.startYear(),
        now);
  }

  private Anniversary findAnniversary(UUID familyId, UUID anniversaryId) {
    return anniversaryRepository.findByIdAndFamilyId(anniversaryId, familyId)
        .orElseThrow(() -> new CustomException(AnniversaryErrorCode.ANNIVERSARY_NOT_FOUND));
  }

  private List<UUID> requireActiveMembers(UUID familyId, List<UUID> memberIds) {
    List<UUID> distinct = memberIds.stream().distinct().toList();
    if (!new HashSet<>(familyAccess.activeMemberIds(familyId)).containsAll(distinct)) {
      throw new CustomException(AnniversaryErrorCode.ANNIVERSARY_MEMBER_INVALID);
    }
    return distinct;
  }

  private void saveMembers(UUID anniversaryId, List<UUID> memberIds) {
    anniversaryMemberRepository.saveAll(
        memberIds.stream().map(memberId -> AnniversaryMember.of(anniversaryId, memberId)).toList());
  }

  /** 여러 기념일의 주인공을 한 번에 읽어 기념일 id별로 묶는다. */
  private Map<UUID, List<UUID>> membersOf(List<Anniversary> anniversaries) {
    List<UUID> ids = anniversaries.stream().map(Anniversary::getId).toList();
    return anniversaryMemberRepository.findAllByAnniversaryIdIn(ids)
        .stream()
        .collect(Collectors.groupingBy(
            AnniversaryMember::getAnniversaryId,
            Collectors.mapping(AnniversaryMember::getUserId, Collectors.toList())));
  }

  /** 내 설정. 줄이 없으면 저장하지 않은 기본값(일주일 전 알림 켬). */
  private AnniversaryPreference preferenceOf(UUID familyId, UUID userId) {
    return anniversaryPreferenceRepository.findByFamilyIdAndUserId(familyId, userId)
        .orElseGet(() -> AnniversaryPreference.defaults(familyId, userId));
  }

  private LocalDate today(UUID familyId) {
    Family family = familyService.findFamily(familyId);
    return LocalDate.ofInstant(Instant.now(clock), ZoneId.of(family.getTimezone()));
  }

  /** 한 사람의 생일이면 그 사람. 앱은 기념일에서 그 사람의 위시리스트로 바로 잇는다. 결혼기념일처럼 둘 이상이면 null. */
  private static UUID wishOwnerOf(Anniversary anniversary, List<UUID> memberIds) {
    if (anniversary.getKind() == AnniversaryKind.BIRTHDAY && memberIds.size() == 1) {
      return memberIds.getFirst();
    }
    return null;
  }

  private AnniversaryResponse toResponse(Anniversary anniversary, List<UUID> memberIds, LocalDate today) {
    return new AnniversaryResponse(
        anniversary.getId(),
        anniversary.getTitle(),
        anniversary.getKind(),
        memberIds,
        anniversary.getMonth(),
        anniversary.getDay(),
        anniversary.isLunar(),
        anniversary.getStartYear(),
        nextDate(anniversary, today),
        wishOwnerOf(anniversary, memberIds));
  }
}
