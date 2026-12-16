package com.osondoson.server.domain.bucket;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.osondoson.server.support.FamilyIntegrationTestSupport;
import java.time.LocalDate;
import java.time.ZoneId;
import org.junit.jupiter.api.Test;

class BucketFlowIntegrationTest extends FamilyIntegrationTestSupport {

  @Test
  void proposeMeTooCommentAndComplete() throws Exception {
    TestFamily family = familyOf("bucket-flow", "엄마", "아빠", "나");
    User mom = family.members()[0];
    User dad = family.members()[1];
    User me = family.members()[2];
    String base = "/api/v1/families/" + family.id() + "/buckets";

    String bucketId = read(callJson(me, post(base),
            "{\"title\":\"아빠랑 지리산 종주\",\"withIds\":[\"" + dad.id() + "\",\"" + me.id() + "\"],"
                + "\"when\":\"NEXT_SPRING\"}")
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.withIds.length()").value(2))
        .andExpect(jsonPath("$.meTooIds[0]").value(me.id().toString()))
        .andExpect(jsonPath("$.meToo").value(true))
        .andExpect(jsonPath("$.done").value(false)), "$.id");

    // 나도는 두 번 눌러도 한 번이다.
    call(dad, put(base + "/" + bucketId + "/me-too")).andExpect(status().isOk());
    call(dad, put(base + "/" + bucketId + "/me-too"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.meTooIds.length()").value(2))
        .andExpect(jsonPath("$.meToo").value(true));
    call(dad, delete(base + "/" + bucketId + "/me-too"))
        .andExpect(jsonPath("$.meTooIds.length()").value(1))
        .andExpect(jsonPath("$.meToo").value(false));

    String commentId = read(callJson(mom, post(base + "/" + bucketId + "/comments"),
            "{\"body\":\"나는 대피소에서 기다릴게\"}")
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.comments[0].authorId").value(mom.id().toString()))
        .andExpect(jsonPath("$.comments[0].mine").value(true)), "$.comments[0].id");
    call(me, delete(base + "/" + bucketId + "/comments/" + commentId))
        .andExpect(status().isForbidden())
        .andExpect(jsonPath("$.code").value("NOT_COMMENT_AUTHOR"));

    // 올린 사람만 고친다. 함께할 사람을 비우면 다 같이다.
    callJson(dad, put(base + "/" + bucketId), "{\"title\":\"x\",\"withIds\":[],\"when\":\"SOMEDAY\"}")
        .andExpect(status().isForbidden())
        .andExpect(jsonPath("$.code").value("NOT_BUCKET_PROPOSER"));
    callJson(me, put(base + "/" + bucketId),
            "{\"title\":\"가족 다 같이 지리산\",\"withIds\":[],\"when\":\"SOMEDAY\",\"whenNote\":\"2027년 여름\"}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.withIds.length()").value(0))
        .andExpect(jsonPath("$.whenNote").value("2027년 여름"))
        .andExpect(jsonPath("$.comments.length()").value(1));

    LocalDate today = LocalDate.ofInstant(clock.instant(), ZoneId.of("Asia/Seoul"));
    callJson(mom, post(base + "/" + bucketId + "/complete"),
            "{\"doneOn\":\"" + today.plusDays(2) + "\"}")
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("BUCKET_DONE_DATE_INVALID"));
    callJson(mom, post(base + "/" + bucketId + "/complete"),
            "{\"doneOn\":\"" + today + "\",\"note\":\"드디어\"}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.done").value(true))
        .andExpect(jsonPath("$.doneById").value(mom.id().toString()));
    callJson(mom, post(base + "/" + bucketId + "/complete"), "{\"doneOn\":\"" + today + "\"}")
        .andExpect(status().isConflict())
        .andExpect(jsonPath("$.code").value("BUCKET_ALREADY_DONE"));

    // 해낸 것은 목록 뒤로 간다.
    callJson(dad, post(base), "{\"title\":\"김장\",\"withIds\":[],\"when\":\"HOLIDAY\"}")
        .andExpect(status().isCreated());
    call(me, get(base))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.items.length()").value(2))
        .andExpect(jsonPath("$.items[0].title").value("김장"))
        .andExpect(jsonPath("$.items[1].done").value(true));

    call(me, delete(base + "/" + bucketId)).andExpect(status().isNoContent());
    call(me, get(base + "/" + bucketId))
        .andExpect(status().isNotFound())
        .andExpect(jsonPath("$.code").value("BUCKET_NOT_FOUND"));
  }

  @Test
  void participantsMustBeFamilyMembers() throws Exception {
    TestFamily family = familyOf("bucket-guard", "엄마");
    User mom = family.members()[0];
    User stranger = signUp("bucket-guard-stranger", "남");

    callJson(mom, post("/api/v1/families/" + family.id() + "/buckets"),
            "{\"title\":\"여행\",\"withIds\":[\"" + stranger.id() + "\"],\"when\":\"THIS_YEAR\"}")
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("BUCKET_MEMBER_INVALID"));
  }
}
