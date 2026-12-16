package com.osondoson.server.domain.media;

import com.osondoson.server.domain.media.dto.CreateUploadRequest;
import com.osondoson.server.domain.media.dto.UploadResponse;
import com.osondoson.server.global.security.CurrentUserId;
import jakarta.validation.Valid;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/**
 * 사진 올리기 1단계 API. 서버는 파일을 받지 않고 저장소 주소만 서명해 준다.
 * 흐름: 1) 여기서 mediaId와 업로드 주소를 받는다. 2) 앱이 그 주소로 파일을 바로 PUT 한다.
 * 3) 앨범 올리기, 위시, 버킷 해냈어요 요청에 mediaId를 넣는다. 그때 서버가 실제로 올라갔는지 확인하고 붙인다(attach).
 * 서버를 거치지 않는 이유: 집 서버(N150)나 GCP 무료 인스턴스로 사진 원본을 받으면 대역폭과 메모리가 금방 바닥난다.
 */
@RestController
@RequiredArgsConstructor
public class MediaController {

  private final MediaService mediaService;

  /** POST /api/v1/families/{familyId}/media/uploads. 사진 한 장마다 한 번 부른다. 201과 함께 mediaId와 업로드 주소를 돌려준다. */
  @PostMapping("/api/v1/families/{familyId}/media/uploads")
  @ResponseStatus(HttpStatus.CREATED)
  public UploadResponse createUpload(
      @CurrentUserId UUID userId,
      @PathVariable UUID familyId,
      @Valid @RequestBody CreateUploadRequest request) {
    return mediaService.createUpload(familyId, userId, request);
  }
}
