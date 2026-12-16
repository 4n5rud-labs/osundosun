package com.osondoson.server.domain.anniversary;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.osondoson.server.support.FamilyIntegrationTestSupport;
import java.time.LocalDate;
import java.time.YearMonth;
import java.time.ZoneId;
import org.junit.jupiter.api.Test;

class AnniversaryFlowIntegrationTest extends FamilyIntegrationTestSupport {

  @Test
  void upcomingOrderLunarAndOccurrences() throws Exception {
    TestFamily family = familyOf("anniv-flow", "엄마", "아빠");
    User mom = family.members()[0];
    User dad = family.members()[1];
    String base = "/api/v1/families/" + family.id() + "/anniversaries";
    LocalDate today = LocalDate.ofInstant(clock.instant(), ZoneId.of("Asia/Seoul"));
    LocalDate soon = today.plusDays(3);

    String birthdayId = read(callJson(mom, post(base),
            "{\"title\":\"아빠 생신\",\"kind\":\"BIRTHDAY\",\"memberIds\":[\"" + dad.id() + "\"],"
                + "\"month\":" + soon.getMonthValue() + ",\"day\":" + soon.getDayOfMonth() + ",\"lunar\":false}")
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.nextDate").value(soon.toString()))
        .andExpect(jsonPath("$.wishOwnerId").value(dad.id().toString())), "$.id");

    // 음력 8월 15일. 다음 날짜는 오늘이나 그 뒤의 양력 날짜다.
    LocalDate chuseok = LunarDates.toSolar(today.getYear(), 8, 15);
    if (chuseok.isBefore(today)) {
      chuseok = LunarDates.toSolar(today.getYear() + 1, 8, 15);
    }
    callJson(dad, post(base),
            "{\"title\":\"할아버지 기일\",\"kind\":\"MEMORIAL\",\"memberIds\":[],\"month\":8,\"day\":15,\"lunar\":true}")
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.nextDate").value(chuseok.toString()))
        .andExpect(jsonPath("$.wishOwnerId").doesNotExist());

    callJson(dad, post(base), "{\"title\":\"x\",\"kind\":\"OTHER\",\"memberIds\":[],\"month\":2,\"day\":30,\"lunar\":false}")
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("ANNIVERSARY_DATE_INVALID"));

    call(dad, get(base))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.anniversaries[0].id").value(birthdayId));

    call(dad, get(base + "/occurrences").param("month", YearMonth.from(soon).toString()))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.occurrences[?(@.anniversaryId == '" + birthdayId + "')].date")
            .value(soon.toString()));

    callJson(dad, put(base + "/settings"), "{\"remindWeekBefore\":false}")
        .andExpect(jsonPath("$.remindWeekBefore").value(false));
    call(mom, get(base + "/settings")).andExpect(jsonPath("$.remindWeekBefore").value(true));

    callJson(dad, put(base + "/" + birthdayId),
            "{\"title\":\"아빠 생신\",\"kind\":\"BIRTHDAY\",\"memberIds\":[\"" + dad.id() + "\"],"
                + "\"month\":1,\"day\":5,\"lunar\":true}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.lunar").value(true));
    call(mom, delete(base + "/" + birthdayId)).andExpect(status().isNoContent());
    call(mom, get(base + "/" + birthdayId))
        .andExpect(status().isNotFound())
        .andExpect(jsonPath("$.code").value("ANNIVERSARY_NOT_FOUND"));
  }
}
