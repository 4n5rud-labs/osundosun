package com.osondoson.server.domain.memo;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.osondoson.server.support.FamilyIntegrationTestSupport;
import java.nio.charset.StandardCharsets;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;

class MemoFlowIntegrationTest extends FamilyIntegrationTestSupport {

  @Autowired
  private JdbcTemplate jdbcTemplate;

  @Test
  void audienceLimitsWhoSeesAndContentIsEncrypted() throws Exception {
    TestFamily family = familyOf("memo-flow", "엄마", "아빠", "나");
    User mom = family.members()[0];
    User dad = family.members()[1];
    User me = family.members()[2];
    String base = "/api/v1/families/" + family.id() + "/memos";

    String openId = read(callJson(me, post(base),
            "{\"category\":\"HOME\",\"title\":\"현관 비밀번호\",\"content\":\"번호: 4821*\",\"locked\":true,\"audienceIds\":[]}")
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.content").value("번호: 4821*"))
        .andExpect(jsonPath("$.locked").value(true)), "$.id");

    // 아빠만 고르면 쓴 나도 자동으로 들어간다.
    String privateId = read(callJson(me, post(base),
            "{\"category\":\"MONEY\",\"title\":\"보험\",\"content\":\"증권번호: 123\",\"locked\":false,"
                + "\"audienceIds\":[\"" + dad.id() + "\"]}")
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.audienceIds.length()").value(2)), "$.id");

    call(mom, get(base))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.memos.length()").value(1))
        .andExpect(jsonPath("$.memos[0].id").value(openId));
    call(mom, get(base + "/" + privateId))
        .andExpect(status().isNotFound())
        .andExpect(jsonPath("$.code").value("MEMO_NOT_FOUND"));
    call(dad, get(base)).andExpect(jsonPath("$.memos.length()").value(2));

    // DB에는 평문이 없다.
    byte[] stored = jdbcTemplate.queryForObject(
        "select content_cipher from memo where id = ?", byte[].class, UUID.fromString(openId));
    assertThat(new String(stored, StandardCharsets.ISO_8859_1)).doesNotContain("4821");

    // 볼 수 있는 사람은 누구나 고친다.
    callJson(mom, put(base + "/" + openId),
            "{\"category\":\"HOME\",\"title\":\"현관 비밀번호\",\"content\":\"번호: 9999*\",\"locked\":true,\"audienceIds\":[]}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.content").value("번호: 9999*"))
        .andExpect(jsonPath("$.updatedById").value(mom.id().toString()));

    callJson(me, post(base), "{\"category\":\"HOME\",\"title\":\"x\",\"content\":\"y\",\"locked\":false,"
            + "\"audienceIds\":[\"" + UUID.randomUUID() + "\"]}")
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("MEMO_AUDIENCE_INVALID"));

    call(mom, delete(base + "/" + privateId)).andExpect(status().isNotFound());
    call(dad, delete(base + "/" + privateId)).andExpect(status().isNoContent());
  }
}
