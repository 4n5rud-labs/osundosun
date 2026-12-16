package com.osondoson.server.domain.family;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.osondoson.server.support.FamilyIntegrationTestSupport;
import java.time.Duration;
import java.time.Instant;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;

/**
 * 빈 가족을 30일 뒤 지울 때 V11의 CASCADE로 딸린 줄(구성원, 호칭, 사진, 파일, 버킷, 메모, 알림)이 한 번에 지워지는지 실제 DB에서 본다.
 * 사진 줄(photo)과 파일 줄(media_object)처럼 서로 NO ACTION으로 묶인 줄도 같은 문장 안에서 같이 지워져야 한다.
 */
class FamilyPurgeIntegrationTest extends FamilyIntegrationTestSupport {

  @Autowired
  private FamilyPurgeJob familyPurgeJob;

  @Autowired
  private JdbcTemplate jdbcTemplate;

  @Test
  void emptyFamilyIsPurgedWithEverythingAfterThirtyDays() throws Exception {
    TestFamily family = familyOf("purge", "엄마", "나");
    User mom = family.members()[0];
    User me = family.members()[1];
    String base = "/api/v1/families/" + family.id();

    callJson(me, put(base + "/nicknames"),
        "{\"nicknames\":[{\"targetUserId\":\"" + mom.id() + "\",\"nickname\":\"엄마\"}]}")
        .andExpect(status().isOk());
    String mediaId = read(callJson(mom, post(base + "/media/uploads"),
        "{\"contentType\":\"image/jpeg\",\"sizeBytes\":1234}").andExpect(status().isCreated()), "$.mediaId");
    callJson(mom, post(base + "/photos"), "{\"photos\":[{\"mediaId\":\"" + mediaId + "\"}]}")
        .andExpect(status().isCreated());
    callJson(mom, post(base + "/buckets"), "{\"title\":\"제주도\",\"withIds\":[],\"when\":\"SOMEDAY\"}")
        .andExpect(status().isCreated());
    callJson(me, post(base + "/memos"),
        "{\"category\":\"HOME\",\"title\":\"와이파이\",\"content\":\"1234\",\"locked\":false,\"audienceIds\":[]}")
        .andExpect(status().isCreated());

    call(mom, post(base + "/leave")).andExpect(status().isNoContent());
    call(me, post(base + "/leave")).andExpect(status().isNoContent());
    UUID familyId = UUID.fromString(family.id());
    assertThat(count("family", familyId)).isEqualTo(1);

    // 29일째에는 아직 남아 있다(운영자가 되살릴 여유).
    familyPurgeJob.runAt(Instant.now(clock).plus(Duration.ofDays(29)));
    assertThat(count("family", familyId)).isEqualTo(1);

    familyPurgeJob.runAt(Instant.now(clock).plus(Duration.ofDays(31)));
    assertThat(count("family", familyId)).isZero();
    for (String table : new String[] {
        "family_member", "member_nickname", "family_invite", "photo", "media_object", "bucket_item", "memo", "notification"}) {
      assertThat(countByFamily(table, familyId)).as(table).isZero();
    }
    // 사람(계정)은 지우지 않는다. 다른 가족에서 계속 쓴다.
    assertThat(jdbcTemplate.queryForObject("select count(*) from app_user where id = ?", Long.class, mom.id()))
        .isEqualTo(1);
  }

  private long count(String table, UUID id) {
    return jdbcTemplate.queryForObject("select count(*) from " + table + " where id = ?", Long.class, id);
  }

  private long countByFamily(String table, UUID familyId) {
    return jdbcTemplate.queryForObject("select count(*) from " + table + " where family_id = ?", Long.class, familyId);
  }
}
