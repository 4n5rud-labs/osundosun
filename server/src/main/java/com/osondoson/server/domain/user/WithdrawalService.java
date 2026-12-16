package com.osondoson.server.domain.user;

import com.osondoson.server.domain.auth.AuthErrorCode;
import com.osondoson.server.domain.auth.entity.SessionRevokeReason;
import com.osondoson.server.domain.family.FamilyAccess;
import com.osondoson.server.domain.family.FamilyService;
import com.osondoson.server.domain.media.MediaService;
import com.osondoson.server.domain.user.entity.AppUser;
import com.osondoson.server.domain.user.repository.AppUserRepository;
import com.osondoson.server.global.error.CustomException;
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

/**
 * 탈퇴. 가족에게 남기는 것(올린 사진, 메모, 가족 일정, 버킷리스트, 댓글, 투표 기록)은 그대로 두고,
 * 나에 관한 기록(호칭, 상태, 걸음, 개인 일정 공유, 위시, 알림, 기기)은 지운다.
 * 소셜 신원 줄도 지우므로 같은 계정으로 다시 로그인하면 새 사용자로 가입된다.
 */
@Service
@RequiredArgsConstructor
public class WithdrawalService {

  /** user_id 하나로 지우면 되는 나만의 기록. */
  private static final List<String> OWN_ROWS = List.of(
      "DELETE FROM user_identity WHERE user_id = :userId",
      "DELETE FROM device_token WHERE user_id = :userId",
      "DELETE FROM device_report WHERE user_id = :userId",
      "DELETE FROM notification_setting WHERE user_id = :userId",
      "DELETE FROM notification WHERE recipient_id = :userId",
      "UPDATE notification SET actor_id = NULL WHERE actor_id = :userId",
      "DELETE FROM member_nickname WHERE viewer_id = :userId OR target_id = :userId",
      "DELETE FROM current_status WHERE user_id = :userId",
      "DELETE FROM status_reaction WHERE from_user_id = :userId OR to_user_id = :userId",
      "DELETE FROM step_daily WHERE user_id = :userId",
      "DELETE FROM step_preference WHERE user_id = :userId",
      "DELETE FROM calendar_share_setting WHERE user_id = :userId",
      "DELETE FROM shared_event WHERE user_id = :userId",
      "DELETE FROM linked_calendar WHERE user_id = :userId",
      "DELETE FROM event_attendee WHERE user_id = :userId",
      "DELETE FROM anniversary_member WHERE user_id = :userId",
      "DELETE FROM anniversary_preference WHERE user_id = :userId",
      "DELETE FROM memo_audience WHERE user_id = :userId",
      "DELETE FROM bucket_me_too WHERE user_id = :userId",
      "DELETE FROM bucket_participant WHERE user_id = :userId",
      "DELETE FROM daily_photo WHERE user_id = :userId");

  private final AppUserRepository appUserRepository;
  private final FamilyAccess familyAccess;
  private final FamilyService familyService;
  private final MediaService mediaService;
  private final UserStatusCache userStatusCache;
  private final NamedParameterJdbcTemplate jdbc;
  private final Clock clock;

  /**
   * UserController.withdraw(DELETE /api/v1/me)가 부른다. 돌려주는 값은 없다.
   * 처리 순서와 이유:
   * 1. 가족 탈퇴를 먼저 한다. FamilyService.leave가 "만든 사람이면 다음 사람에게 넘기고, 마지막 사람이면 가족 정리"를 이미 하므로 그 규칙을 그대로 쓴다.
   * 2. 모든 기기의 세션을 끊는다. 리프레시가 막히고, 남은 액세스 토큰은 UserStatusInterceptor가 WITHDRAWN으로 막는다.
   * 3. 위시는 사진 파일이 저장소에 있어서 media id를 먼저 모은 뒤 줄을 지우고 파일을 지운다.
   * 4. 나머지 개인 기록은 OWN_ROWS의 SQL로 지운다. 엔티티를 하나씩 읽어 지우면 테이블 20여 개를 모두 조회해야 해서 JDBC로 바로 지운다.
   * 5. 마지막에 app_user 줄은 지우지 않고 이름만 비운다. 사진, 메모, 댓글이 uploader_id 같은 외래 키로 이 줄을 가리키기 때문이다.
   * 한 트랜잭션이라 중간에 실패하면 전부 되돌아간다. 저장소 파일 삭제만은 되돌릴 수 없지만, 위시 줄이 같이 롤백돼도 사진이 깨져 보일 뿐 개인정보는 남지 않는다.
   */
  @Transactional
  public void withdraw(UUID userId) {
    AppUser user = appUserRepository.findById(userId)
        .orElseThrow(() -> new CustomException(AuthErrorCode.TOKEN_INVALID));
    Instant now = Instant.now(clock);

    // 만든 사람이면 다음 사람에게 넘기고, 마지막 사람이면 가족을 지우는 규칙을 그대로 쓴다.
    familyAccess.activeFamilyIds(userId).forEach(familyId -> familyService.leave(familyId, userId));

    MapSqlParameterSource params = new MapSqlParameterSource("userId", userId)
        .addValue("now", Timestamp.from(now))
        .addValue("reason", SessionRevokeReason.WITHDRAWN.name());
    jdbc.update("""
        UPDATE auth_session SET revoked_at = :now, revoke_reason = :reason
         WHERE user_id = :userId AND revoked_at IS NULL
        """, params);

    List<UUID> wishMediaIds = jdbc.queryForList(
        "SELECT media_id FROM wish_item WHERE owner_id = :userId AND media_id IS NOT NULL", params, UUID.class);
    jdbc.update("DELETE FROM wish_item WHERE owner_id = :userId", params);
    wishMediaIds.forEach(mediaService::delete);

    OWN_ROWS.forEach(sql -> jdbc.update(sql, params));

    user.withdraw(now);
    userStatusCache.evict(userId);
  }
}
