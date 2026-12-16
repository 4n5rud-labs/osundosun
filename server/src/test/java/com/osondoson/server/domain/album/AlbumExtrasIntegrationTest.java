package com.osondoson.server.domain.album;

import static org.hamcrest.Matchers.endsWith;
import static org.hamcrest.Matchers.hasItem;
import static org.hamcrest.Matchers.not;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.osondoson.server.support.FamilyIntegrationTestSupport;
import java.time.Instant;
import java.time.YearMonth;
import java.time.ZoneId;
import org.junit.jupiter.api.Test;

class AlbumExtrasIntegrationTest extends FamilyIntegrationTestSupport {

  @Test
  void thumbnailDailyHistoryAndExport() throws Exception {
    TestFamily family = familyOf("album-extras", "엄마", "나");
    User mom = family.members()[0];
    User me = family.members()[1];
    String base = "/api/v1/families/" + family.id();

    callJson(mom, post(base + "/media/uploads"),
            "{\"contentType\":\"image/png\",\"sizeBytes\":1000,\"thumbSizeBytes\":2000000}")
        .andExpect(status().isBadRequest());
    var upload = callJson(mom, post(base + "/media/uploads"),
            "{\"contentType\":\"image/png\",\"sizeBytes\":1000,\"thumbSizeBytes\":200}")
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.thumbUploadUrl").value(endsWith("_thumb.jpg")))
        .andExpect(jsonPath("$.thumbHeaders['Content-Type']").value("image/jpeg"));
    String mediaId = read(upload, "$.mediaId");
    String noThumb = read(callJson(mom, post(base + "/media/uploads"),
            "{\"contentType\":\"image/jpeg\",\"sizeBytes\":1000}")
        .andExpect(jsonPath("$.thumbUploadUrl").doesNotExist()), "$.mediaId");

    String photoId = read(callJson(mom, post(base + "/photos"),
            "{\"photos\":[{\"mediaId\":\"" + mediaId + "\",\"caption\":\"마당\"},{\"mediaId\":\"" + noThumb + "\"}]}")
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$[0].url").value(endsWith(".png")))
        .andExpect(jsonPath("$[0].thumbUrl").value(endsWith("_thumb.jpg")))
        .andExpect(jsonPath("$[1].thumbUrl").value(endsWith(".jpg")))
        .andExpect(jsonPath("$[1].thumbUrl").value(not(endsWith("_thumb.jpg")))), "$[0].id");

    callJson(mom, put(base + "/album/today"), "{\"photoId\":\"" + photoId + "\"}").andExpect(status().isOk());
    String month = YearMonth.from(Instant.now(clock).atZone(ZoneId.of("Asia/Seoul"))).toString();
    call(me, get(base + "/album/daily"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.month").value(month))
        .andExpect(jsonPath("$.days.length()").value(1))
        .andExpect(jsonPath("$.days[0].picks[0].memberId").value(mom.id().toString()))
        .andExpect(jsonPath("$.days[0].picks[0].photo.url").value(endsWith("_thumb.jpg")));
    call(me, get(base + "/album/daily").param("month", "2001-01"))
        .andExpect(jsonPath("$.days.length()").value(0));
    call(me, get(base + "/album/daily").param("month", "nope")).andExpect(status().isBadRequest());

    callJson(me, post(base + "/memos"), "{\"category\":\"HOME\",\"title\":\"도어락\",\"content\":\"0000\",\"locked\":false,\"audienceIds\":[]}")
        .andExpect(status().isCreated());
    call(me, get(base + "/export"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.familyName").value("우리 가족"))
        .andExpect(jsonPath("$.photos.length()").value(2))
        .andExpect(jsonPath("$.photos[?(@.caption == '마당')].fileName").value(hasItem(endsWith(".png"))))
        .andExpect(jsonPath("$.memos.length()").value(1))
        .andExpect(jsonPath("$.memos[0].content").value("0000"));

    // 내려받기 도중 주소가 만료되면 새 주소를 받는다. 모르는 id는 빠진다.
    callJson(me, post(base + "/export/photo-urls"),
            "{\"photoIds\":[\"" + photoId + "\",\"" + java.util.UUID.randomUUID() + "\"]}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.urls.length()").value(1))
        .andExpect(jsonPath("$.urls[0].photoId").value(photoId))
        .andExpect(jsonPath("$.urls[0].url").value(endsWith(".png")))
        .andExpect(jsonPath("$.urlsExpireAt").exists());
  }
}
