package com.osondoson.server.domain.app;

import com.osondoson.server.domain.family.FamilyAccess;
import java.sql.Timestamp;
import java.time.Clock;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.namedparam.MapSqlParameterSource;
import org.springframework.jdbc.core.namedparam.NamedParameterJdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** 앱 버전 안내와 기기 상태. device_report는 엔티티 없이 JdbcTemplate으로 다룬다(upsert와 DISTINCT ON 한 번씩이라 JPA 엔티티를 두는 이득이 없다). */
@Service
@RequiredArgsConstructor
public class AppService {

  private final AppReleaseProperties release;
  private final FamilyAccess familyAccess;
  private final NamedParameterJdbcTemplate jdbc;
  private final Clock clock;

  /** AppController.version이 부른다. current가 없으면 두 플래그 모두 false(앱이 버전을 못 읽어도 쓰는 길을 막지 않는다). */
  public AppVersionResponse version(String current) {
    boolean available = false;
    boolean required = false;
    if (current != null && !current.isBlank()) {
      available = AppVersion.isOlder(current, release.latestVersion());
      required = AppVersion.isOlder(current, release.minVersion());
    }
    return new AppVersionResponse(
        release.latestVersion(), release.minVersion(), release.downloadUrl(), release.releaseNotes(),
        available, required);
  }

  /** AppController.report가 부른다. (사람, 기기)마다 한 줄을 덮어쓴다. 켤 때마다 줄이 쌓이지 않게 upsert로 한다. */
  @Transactional
  public void report(UUID userId, DeviceReportRequest request) {
    MapSqlParameterSource params = new MapSqlParameterSource()
        .addValue("userId", userId)
        .addValue("deviceId", request.deviceId())
        .addValue("platform", request.platform().name())
        .addValue("appVersion", request.appVersion())
        .addValue("notifications", request.notificationsAllowed())
        .addValue("steps", request.stepsAllowed())
        .addValue("now", Timestamp.from(Instant.now(clock)));
    jdbc.update("""
        INSERT INTO device_report (user_id, device_id, platform, app_version, notifications_allowed,
                                   steps_allowed, reported_at)
        VALUES (:userId, :deviceId, :platform, :appVersion, :notifications, :steps, :now)
        ON CONFLICT (user_id, device_id) DO UPDATE
           SET platform = EXCLUDED.platform,
               app_version = EXCLUDED.app_version,
               notifications_allowed = EXCLUDED.notifications_allowed,
               steps_allowed = EXCLUDED.steps_allowed,
               reported_at = EXCLUDED.reported_at
        """, params);
  }

  /** AppController.familyDevices가 부른다. 구성원마다 가장 최근에 보고한 기기 한 대만 DISTINCT ON으로 고른다(폰을 바꾼 사람의 옛 폰이 같이 나오지 않게). */
  @Transactional(readOnly = true)
  public MemberDeviceListResponse familyDevices(UUID familyId, UUID userId) {
    familyAccess.requireActiveMember(familyId, userId);
    List<UUID> memberIds = familyAccess.activeMemberIds(familyId);
    List<MemberDeviceResponse> devices = jdbc.query("""
            SELECT DISTINCT ON (user_id) user_id, reported_at, app_version, notifications_allowed, steps_allowed
              FROM device_report
             WHERE user_id IN (:memberIds)
             ORDER BY user_id, reported_at DESC
            """,
        new MapSqlParameterSource("memberIds", memberIds),
        (rs, rowNum) -> {
          String appVersion = rs.getString("app_version");
          return new MemberDeviceResponse(
              rs.getObject("user_id", UUID.class),
              rs.getTimestamp("reported_at").toInstant(),
              appVersion,
              rs.getBoolean("notifications_allowed"),
              rs.getBoolean("steps_allowed"),
              AppVersion.isOlder(appVersion, release.latestVersion()));
        });
    return new MemberDeviceListResponse(devices);
  }
}
