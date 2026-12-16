package com.osondoson.server.domain.anniversary.dto;

import com.osondoson.server.domain.anniversary.entity.Anniversary;
import com.osondoson.server.domain.anniversary.entity.AnniversaryKind;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

/** lunar가 true면 month, day는 음력이다. memberIds가 비면 구성원이 아닌 사람의 날이다(기일 등). */
public record AnniversaryRequest(
    @NotBlank(message = "이름을 입력해 주세요.")
    @Size(max = Anniversary.TITLE_MAX_LENGTH, message = "이름은 30자 이하로 입력해 주세요.")
    String title,
    @NotNull(message = "종류를 골라 주세요.")
    AnniversaryKind kind,
    @NotNull(message = "누구의 기념일인지 보내 주세요.")
    @Size(max = 20, message = "사람이 너무 많습니다.")
    List<@NotNull UUID> memberIds,
    @Min(value = 1, message = "월을 다시 확인해 주세요.")
    @Max(value = 12, message = "월을 다시 확인해 주세요.")
    int month,
    @Min(value = 1, message = "일을 다시 확인해 주세요.")
    @Max(value = 31, message = "일을 다시 확인해 주세요.")
    int day,
    boolean lunar,
    @Min(value = 1900, message = "첫해를 다시 확인해 주세요.")
    @Max(value = 2100, message = "첫해를 다시 확인해 주세요.")
    Integer startYear
) {
}
