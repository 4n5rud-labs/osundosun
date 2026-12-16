package com.osondoson.server.domain.family.dto;

import com.osondoson.server.domain.family.entity.Family;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record RenameFamilyRequest(
    @NotBlank(message = "가족 이름을 입력해 주세요.")
    @Size(max = Family.NAME_MAX_LENGTH, message = "가족 이름은 20자 이하로 입력해 주세요.")
    String name
) {
}
