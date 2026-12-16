package com.osondoson.server.domain.wish.dto;

import com.osondoson.server.domain.wish.entity.WishItem;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;
import java.util.UUID;

/**
 * 올리기와 고치기에 같이 쓴다. 고칠 때도 모든 칸을 보낸다(빈 칸은 지운다는 뜻).
 * photoMediaId는 사진 올리기로 받은 mediaId다. 사진을 그대로 두려면 받았던 photoMediaId를 다시 보낸다.
 */
public record WishRequest(
    @NotBlank(message = "갖고 싶은 것을 입력해 주세요.")
    @Size(max = WishItem.TITLE_MAX_LENGTH, message = "40자 이하로 입력해 주세요.")
    String title,
    @PositiveOrZero(message = "가격은 0원 이상으로 입력해 주세요.")
    @Max(value = 100_000_000, message = "가격은 1억 원 이하로 입력해 주세요.")
    Integer price,
    @Size(max = WishItem.URL_MAX_LENGTH, message = "링크가 너무 깁니다.")
    @Pattern(regexp = "^$|^https?://\\S+$", message = "http나 https로 시작하는 링크를 넣어 주세요.")
    String link,
    @Size(max = WishItem.NOTE_MAX_LENGTH, message = "한마디는 200자 이하로 입력해 주세요.")
    String note,
    UUID photoMediaId
) {
}
