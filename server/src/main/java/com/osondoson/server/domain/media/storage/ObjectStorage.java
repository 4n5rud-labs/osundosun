package com.osondoson.server.domain.media.storage;

import java.time.Instant;
import java.util.Map;

/** 파일 저장소. 서버는 파일 내용을 다루지 않고, 앱이 presigned URL로 직접 올리고 받는다. */
public interface ObjectStorage {

  /** 업로드 주소를 서명해 돌려준다. MediaService.createUpload가 부른다. */
  PresignedUpload presignUpload(String key, String contentType, long sizeBytes);

  /** 내려받기 주소를 서명해 돌려준다. 응답을 만들 때마다 부른다. */
  String presignDownload(String key);

  /** 파일이 실제로 올라갔는지. attach 때 확인한다. */
  boolean exists(String key);

  /** 파일을 지운다. */
  void delete(String key);

  /** 앱은 url에 method로 headers를 그대로 붙여 파일을 보낸다. */
  record PresignedUpload(String url, String method, Map<String, String> headers, Instant expiresAt) {
  }
}
