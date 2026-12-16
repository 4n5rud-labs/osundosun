package com.osondoson.server.domain.poll.dto;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * memberIds는 지금 구성원이다. 앱은 여기서 voterIds를 빼서 아직 안 한 사람을 보여 준다.
 * addedById는 만든 사람이 아닌 가족이 더한 선택지에만 들어간다.
 * decidedOptionId는 끝난 뒤 만든 사람이 정한 결과다(정하지 않았으면 null).
 */
public record PollResponse(
    UUID id,
    String question,
    boolean multiple,
    boolean allowAdd,
    UUID createdById,
    Instant createdAt,
    Instant deadline,
    boolean closed,
    Instant closedAt,
    UUID decidedOptionId,
    List<UUID> memberIds,
    List<UUID> myOptionIds,
    List<OptionResponse> options
) {

  public record OptionResponse(UUID id, String label, List<UUID> voterIds, UUID addedById) {
  }
}
