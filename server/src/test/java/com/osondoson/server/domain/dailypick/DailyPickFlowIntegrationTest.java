package com.osondoson.server.domain.dailypick;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.osondoson.server.support.FamilyIntegrationTestSupport;
import com.osondoson.server.support.MutableClock;
import java.time.Duration;
import java.time.LocalDate;
import java.time.YearMonth;
import java.time.ZoneId;
import org.junit.jupiter.api.Test;

class DailyPickFlowIntegrationTest extends FamilyIntegrationTestSupport {

  @Test
  void resultOpensAfterPickingAndQuestionChangesAtMidnight() throws Exception {
    TestFamily family = familyOf("pick-flow", "엄마", "아빠", "나");
    User mom = family.members()[0];
    User dad = family.members()[1];
    User me = family.members()[2];
    String base = "/api/v1/families/" + family.id() + "/daily-pick";
    LocalDate today = LocalDate.ofInstant(clock.instant(), ZoneId.of("Asia/Seoul"));

    // 둘이 열어도 같은 질문이다.
    String question = read(call(mom, get(base + "/today"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.totalCount").value(3))
        .andExpect(jsonPath("$.pickedCount").value(0))
        .andExpect(jsonPath("$.winnerId").doesNotExist()), "$.question");
    call(dad, get(base + "/today")).andExpect(jsonPath("$.question").value(question));

    callJson(mom, put(base + "/today/vote"), "{\"memberId\":\"" + dad.id() + "\",\"reason\":\"라면은 아빠\"}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.myPickId").value(dad.id().toString()))
        .andExpect(jsonPath("$.winnerId").value(dad.id().toString()));
    call(me, get(base + "/results/" + today))
        .andExpect(status().isForbidden())
        .andExpect(jsonPath("$.code").value("PICK_RESULT_LOCKED"));

    callJson(me, put(base + "/today/vote"), "{\"memberId\":\"" + me.id() + "\"}").andExpect(status().isOk());
    // 바꾸면 덮어쓴다.
    callJson(me, put(base + "/today/vote"), "{\"memberId\":\"" + dad.id() + "\",\"reason\":\" \"}")
        .andExpect(jsonPath("$.pickedCount").value(2))
        .andExpect(jsonPath("$.winnerVotes").value(2))
        .andExpect(jsonPath("$.reasonCount").value(1));

    call(me, get(base + "/results/" + today))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.votes[0].memberId").value(dad.id().toString()))
        .andExpect(jsonPath("$.votes[0].voterIds.length()").value(2))
        .andExpect(jsonPath("$.reasons.length()").value(1))
        .andExpect(jsonPath("$.winnerMonthCount").value(1));

    callJson(me, put(base + "/today/vote"), "{\"memberId\":\"00000000-0000-0000-0000-000000000000\"}")
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("PICK_TARGET_INVALID"));

    // 다음 날이 되면 새 질문이고, 어제 결과는 고르지 않은 아빠도 본다.
    ((MutableClock) clock).advance(Duration.ofDays(1));
    User dadAgain = login("pick-flow-1");
    String tomorrowQuestion = read(call(dadAgain, get(base + "/today"))
        .andExpect(jsonPath("$.pickedCount").value(0)), "$.question");
    assertThat(tomorrowQuestion).isNotEqualTo(question);
    call(dadAgain, get(base + "/results/" + today)).andExpect(status().isOk());
    call(dadAgain, get(base + "/history").param("month", YearMonth.from(today).toString()))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.entries[0].winnerId").value(dad.id().toString()))
        .andExpect(jsonPath("$.countsByMember[0].count").value(1));
  }
}
