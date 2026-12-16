package com.osondoson.server.domain.album;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import com.osondoson.server.support.FamilyIntegrationTestSupport;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import org.junit.jupiter.api.Test;

class AlbumFlowIntegrationTest extends FamilyIntegrationTestSupport {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private String upload(User user, String familyId) throws Exception {
    return read(callJson(user, post("/api/v1/families/" + familyId + "/media/uploads"),
            "{\"contentType\":\"image/jpeg\",\"sizeBytes\":123456}")
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.method").value("PUT"))
        .andExpect(jsonPath("$.headers['Content-Type']").value("image/jpeg")), "$.mediaId");
  }

  @Test
  void uploadListHeartCommentAndDelete() throws Exception {
    TestFamily family = familyOf("album-flow", "엄마", "나");
    User mom = family.members()[0];
    User me = family.members()[1];
    String base = "/api/v1/families/" + family.id();

    String first = upload(mom, family.id());
    String second = upload(mom, family.id());
    String body = callJson(mom, post(base + "/photos"),
            "{\"photos\":[{\"mediaId\":\"" + first + "\",\"takenAt\":\"2024-05-05T03:00:00Z\",\"caption\":\"어린이날\","
                + "\"place\":\"한강\"},{\"mediaId\":\"" + second + "\"}]}")
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.length()").value(2))
        .andExpect(jsonPath("$[0].caption").value("어린이날"))
        .andExpect(jsonPath("$[0].url").isNotEmpty())
        .andExpect(jsonPath("$[0].mine").value(true))
        .andReturn().getResponse().getContentAsString();
    String oldPhoto = JsonPath.read(body, "$[0].id");
    String newPhoto = JsonPath.read(body, "$[1].id");

    // 한 번 쓴 파일은 다시 붙일 수 없고, 남이 올린 파일도 붙일 수 없다.
    callJson(mom, post(base + "/photos"), "{\"photos\":[{\"mediaId\":\"" + first + "\"}]}")
        .andExpect(status().isConflict())
        .andExpect(jsonPath("$.code").value("MEDIA_ALREADY_USED"));
    String momsPending = upload(mom, family.id());
    callJson(me, post(base + "/photos"), "{\"photos\":[{\"mediaId\":\"" + momsPending + "\"}]}")
        .andExpect(status().isNotFound())
        .andExpect(jsonPath("$.code").value("MEDIA_NOT_FOUND"));

    call(me, get(base + "/photos"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.photos.length()").value(2))
        .andExpect(jsonPath("$.photos[0].id").value(newPhoto))
        .andExpect(jsonPath("$.photos[1].id").value(oldPhoto))
        .andExpect(jsonPath("$.photos[1].mine").value(false))
        .andExpect(jsonPath("$.nextCursor").doesNotExist());
    call(me, get(base + "/photos").param("year", "2024"))
        .andExpect(jsonPath("$.photos.length()").value(1));

    call(me, put(base + "/photos/" + oldPhoto + "/heart")).andExpect(status().isOk());
    call(me, put(base + "/photos/" + oldPhoto + "/heart"))
        .andExpect(jsonPath("$.photo.heartCount").value(1))
        .andExpect(jsonPath("$.photo.hearted").value(true));
    String commentId = read(callJson(me, post(base + "/photos/" + oldPhoto + "/comments"), "{\"body\":\"그립다\"}")
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.comments[0].mine").value(true)), "$.comments[0].id");
    call(mom, get(base + "/photos/" + oldPhoto))
        .andExpect(jsonPath("$.heartIds[0]").value(me.id().toString()))
        .andExpect(jsonPath("$.photo.commentCount").value(1))
        .andExpect(jsonPath("$.comments[0].mine").value(false));
    call(mom, delete(base + "/photos/" + oldPhoto + "/comments/" + commentId))
        .andExpect(status().isForbidden())
        .andExpect(jsonPath("$.code").value("NOT_COMMENT_AUTHOR"));

    // 찍은 때가 미래면 지금으로 둔다.
    callJson(mom, put(base + "/photos/" + oldPhoto), "{\"takenAt\":\"2099-01-01T00:00:00Z\",\"caption\":\"바꿈\"}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.photo.caption").value("바꿈"))
        .andExpect(jsonPath("$.photo.place").doesNotExist());
    callJson(me, put(base + "/photos/" + oldPhoto), "{\"takenAt\":\"2024-01-01T00:00:00Z\"}")
        .andExpect(status().isForbidden())
        .andExpect(jsonPath("$.code").value("NOT_PHOTO_UPLOADER"));

    call(me, delete(base + "/photos/" + oldPhoto)).andExpect(status().isForbidden());
    call(mom, delete(base + "/photos/" + oldPhoto)).andExpect(status().isNoContent());
    call(me, get(base + "/photos/" + oldPhoto))
        .andExpect(status().isNotFound())
        .andExpect(jsonPath("$.code").value("PHOTO_NOT_FOUND"));
  }

  @Test
  void rejectsBadUploadsAndOutsiders() throws Exception {
    TestFamily family = familyOf("album-guard", "아빠");
    User dad = family.members()[0];
    User stranger = signUp("album-guard-stranger", "남");
    String uploads = "/api/v1/families/" + family.id() + "/media/uploads";

    callJson(dad, post(uploads), "{\"contentType\":\"application/pdf\",\"sizeBytes\":10}")
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("MEDIA_TYPE_UNSUPPORTED"));
    callJson(dad, post(uploads), "{\"contentType\":\"image/png\",\"sizeBytes\":30000000}")
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("MEDIA_TOO_LARGE"));
    // 가족이 아닌 사람에게는 가족이 있는지도 알려 주지 않는다.
    callJson(stranger, post(uploads), "{\"contentType\":\"image/png\",\"sizeBytes\":10}")
        .andExpect(status().isNotFound());
    call(stranger, get("/api/v1/families/" + family.id() + "/album")).andExpect(status().isNotFound());
    call(dad, get("/api/v1/families/" + family.id() + "/photos").param("cursor", "엉터리"))
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("ALBUM_CURSOR_INVALID"));
  }

  @Test
  void pagesThroughPhotosTakenAtTheSameTime() throws Exception {
    TestFamily family = familyOf("album-page", "나");
    User me = family.members()[0];
    String base = "/api/v1/families/" + family.id();
    StringBuilder photos = new StringBuilder();
    for (int i = 0; i < 5; i++) {
      if (i > 0) {
        photos.append(',');
      }
      photos.append("{\"mediaId\":\"").append(upload(me, family.id()))
          .append("\",\"takenAt\":\"2025-01-01T00:00:00Z\"}");
    }
    callJson(me, post(base + "/photos"), "{\"photos\":[" + photos + "]}").andExpect(status().isCreated());

    List<String> seen = new ArrayList<>();
    String cursor = null;
    int pages = 0;
    do {
      var request = get(base + "/photos").param("size", "2");
      if (cursor != null) {
        request.param("cursor", cursor);
      }
      String body = call(me, request).andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
      seen.addAll(JsonPath.read(body, "$.photos[*].id"));
      cursor = JsonPath.read(body, "$.nextCursor");
      pages++;
    } while (cursor != null);
    assertThat(pages).isEqualTo(3);
    assertThat(seen).hasSize(5);
    assertThat(new HashSet<>(seen)).hasSize(5);
  }

  @Test
  void foldersTodayPickAndOneYearAgo() throws Exception {
    TestFamily family = familyOf("album-folder", "엄마", "나");
    User mom = family.members()[0];
    User me = family.members()[1];
    String base = "/api/v1/families/" + family.id();
    LocalDate today = LocalDate.ofInstant(Instant.now(clock), SEOUL);
    Instant yearAgoNoon = today.minusYears(1).atTime(12, 0).atZone(SEOUL).toInstant();

    String folderId = read(callJson(mom, post(base + "/album/folders"), "{\"name\":\"제주 여행\"}")
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.kind").value("NORMAL"))
        .andExpect(jsonPath("$.photoCount").value(0)), "$.id");
    String body = callJson(me, post(base + "/photos"),
            "{\"folderId\":\"" + folderId + "\",\"photos\":[{\"mediaId\":\"" + upload(me, family.id())
                + "\",\"takenAt\":\"" + yearAgoNoon + "\"},{\"mediaId\":\"" + upload(me, family.id()) + "\"}]}")
        .andExpect(status().isCreated())
        .andReturn().getResponse().getContentAsString();
    String yearAgoPhoto = JsonPath.read(body, "$[0].id");
    String todayPhoto = JsonPath.read(body, "$[1].id");

    callJson(mom, put(base + "/album/today"), "{\"photoId\":\"" + todayPhoto + "\"}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.todayPicks.length()").value(1))
        .andExpect(jsonPath("$.todayPicks[0].memberId").value(mom.id().toString()));
    callJson(me, put(base + "/album/today"), "{\"photoId\":\"" + yearAgoPhoto + "\"}").andExpect(status().isOk());
    callJson(me, put(base + "/album/today"), "{\"photoId\":\"" + todayPhoto + "\"}").andExpect(status().isOk());

    call(me, get(base + "/album"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.totalCount").value(2))
        .andExpect(jsonPath("$.today").value(today.toString()))
        .andExpect(jsonPath("$.todayPicks.length()").value(2))
        .andExpect(jsonPath("$.todayPicks[1].photo.id").value(todayPhoto))
        .andExpect(jsonPath("$.oneYearAgo.photos.length()").value(1))
        .andExpect(jsonPath("$.oneYearAgo.photos[0].id").value(yearAgoPhoto))
        .andExpect(jsonPath("$.folders[0].photoCount").value(2))
        .andExpect(jsonPath("$.folders[0].coverUrl").isNotEmpty())
        .andExpect(jsonPath("$.years[0].year").value(today.getYear()))
        .andExpect(jsonPath("$.years.length()").value(2));

    call(me, delete(base + "/album/today"))
        .andExpect(jsonPath("$.todayPicks.length()").value(1));

    // 폴더에서 빼고 넣기
    callJson(me, put(base + "/photos/folder"), "{\"photoIds\":[\"" + yearAgoPhoto + "\"],\"folderId\":null}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.folders[0].photoCount").value(1));
    call(me, get(base + "/photos").param("folderId", folderId))
        .andExpect(jsonPath("$.photos.length()").value(1))
        .andExpect(jsonPath("$.photos[0].id").value(todayPhoto));
    callJson(me, put(base + "/photos/folder"),
            "{\"photoIds\":[\"" + yearAgoPhoto + "\",\"00000000-0000-0000-0000-000000000001\"],\"folderId\":\"" + folderId + "\"}")
        .andExpect(status().isNotFound());

    callJson(me, put(base + "/album/folders/" + folderId), "{\"name\":\"제주 2025\"}")
        .andExpect(jsonPath("$.name").value("제주 2025"))
        .andExpect(jsonPath("$.photoCount").value(1));
    // 폴더를 지워도 사진은 남는다.
    call(mom, delete(base + "/album/folders/" + folderId)).andExpect(status().isNoContent());
    call(me, get(base + "/album"))
        .andExpect(jsonPath("$.totalCount").value(2))
        .andExpect(jsonPath("$.folders.length()").value(0));
  }

  @Test
  void bucketAndWishPhotos() throws Exception {
    TestFamily family = familyOf("album-link", "아빠", "나");
    User dad = family.members()[0];
    User me = family.members()[1];
    String base = "/api/v1/families/" + family.id();

    String bucketId = read(callJson(dad, post(base + "/buckets"), "{\"title\":\"제주도 한 달 살기\",\"withIds\":[],\"when\":\"SOMEDAY\"}")
        .andExpect(status().isCreated()), "$.id");
    String a = upload(me, family.id());
    String b = upload(me, family.id());
    callJson(me, post(base + "/buckets/" + bucketId + "/complete"),
            "{\"doneOn\":\"" + LocalDate.ofInstant(Instant.now(clock), SEOUL) + "\",\"photoMediaIds\":[\"" + a + "\",\"" + b + "\"]}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.done").value(true))
        .andExpect(jsonPath("$.donePhotos.length()").value(2))
        .andExpect(jsonPath("$.donePhotos[0].url").isNotEmpty());

    String bucketFolderId = read(call(dad, get(base + "/album"))
        .andExpect(jsonPath("$.totalCount").value(2))
        .andExpect(jsonPath("$.folders[0].kind").value("BUCKET"))
        .andExpect(jsonPath("$.folders[0].name").value("버킷리스트"))
        .andExpect(jsonPath("$.folders[0].photoCount").value(2)), "$.folders[0].id");
    callJson(dad, put(base + "/album/folders/" + bucketFolderId), "{\"name\":\"바꿈\"}")
        .andExpect(status().isConflict())
        .andExpect(jsonPath("$.code").value("BUCKET_FOLDER_LOCKED"));
    call(dad, delete(base + "/album/folders/" + bucketFolderId)).andExpect(status().isConflict());

    // 앨범에서 지운 사진은 버킷에서도 빠진다.
    String photoId = read(call(dad, get(base + "/buckets/" + bucketId)), "$.donePhotos[0].id");
    call(me, delete(base + "/photos/" + photoId)).andExpect(status().isNoContent());
    call(dad, get(base + "/buckets/" + bucketId)).andExpect(jsonPath("$.donePhotos.length()").value(1));

    // 위시 사진: 붙이고, 그대로 두고, 바꾸고, 빼기
    String wishMedia = upload(me, family.id());
    String wishId = read(callJson(me, post(base + "/wishes"),
            "{\"title\":\"카메라\",\"photoMediaId\":\"" + wishMedia + "\"}")
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.photoMediaId").value(wishMedia))
        .andExpect(jsonPath("$.photoUrl").isNotEmpty()), "$.id");
    callJson(me, put(base + "/wishes/" + wishId), "{\"title\":\"필름 카메라\",\"photoMediaId\":\"" + wishMedia + "\"}")
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.photoMediaId").value(wishMedia));
    String nextMedia = upload(me, family.id());
    callJson(me, put(base + "/wishes/" + wishId), "{\"title\":\"필름 카메라\",\"photoMediaId\":\"" + nextMedia + "\"}")
        .andExpect(jsonPath("$.photoMediaId").value(nextMedia));
    call(dad, get(base + "/wishes").param("ownerId", me.id().toString()))
        .andExpect(jsonPath("$.wishes[0].photoUrl").isNotEmpty());
    callJson(me, put(base + "/wishes/" + wishId), "{\"title\":\"필름 카메라\"}")
        .andExpect(jsonPath("$.photoMediaId").doesNotExist())
        .andExpect(jsonPath("$.photoUrl").doesNotExist());
    // 앨범 사진에 쓴 파일은 위시에 쓸 수 없다.
    callJson(me, put(base + "/wishes/" + wishId), "{\"title\":\"필름 카메라\",\"photoMediaId\":\"" + b + "\"}")
        .andExpect(status().isConflict());
  }
}
