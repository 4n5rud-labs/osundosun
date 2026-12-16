package com.osondoson.server.domain.poll.dto;

import java.util.List;
import java.util.UUID;

/** 이번에 알림이 갈 사람. 6시간 안에 이미 받은 사람과 나는 빠진다. */
public record NudgeResponse(List<UUID> nudgedUserIds) {
}
