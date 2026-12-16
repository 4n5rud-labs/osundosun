package com.osondoson.server.domain.poll.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * 투표 선택지. addedBy는 더한 사람으로, 만든 사람이 아닌 가족이 더한 선택지에 "누가 더했어요"를 보여 줄 때 쓴다.
 * sortOrder는 화면 순서다. 더한 선택지는 맨 뒤에 붙는다.
 */
@Entity
@Table(name = "poll_option")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class PollOption extends UuidEntity {

  public static final int LABEL_MAX_LENGTH = 40;

  @Column(nullable = false)
  private UUID pollId;

  @Column(nullable = false, length = LABEL_MAX_LENGTH)
  private String label;

  @Column(nullable = false)
  private UUID addedBy;

  @Column(nullable = false)
  private short sortOrder;

  /** 선택지 한 줄. sortOrder는 smallint 칸이라 short로 바꿔 넣는다(최대 20개라 넘치지 않는다). */
  public static PollOption of(UUID pollId, String label, UUID addedBy, int sortOrder) {
    PollOption option = new PollOption();
    option.pollId = pollId;
    option.label = label;
    option.addedBy = addedBy;
    option.sortOrder = (short) sortOrder;
    return option;
  }
}
