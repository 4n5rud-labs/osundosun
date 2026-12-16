package com.osondoson.server.domain.export;

import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/**
 * POST .../export/photo-urls 요청. 내려받는 도중 주소가 만료될 때 앱이 남은 사진의 새 주소를 묶어서 받는다.
 * 200개로 묶는 이유: 한 번에 너무 많이 서명하면 응답이 커지고, 너무 적으면 요청이 잦아진다. 200개면 보통 수 분 분량이다.
 */
public record ExportPhotoUrlsRequest(
    @NotEmpty(message = "사진을 하나 이상 보내 주세요.")
    @Size(max = 200, message = "한 번에 200장까지 받을 수 있습니다.")
    List<UUID> photoIds
) {
}
