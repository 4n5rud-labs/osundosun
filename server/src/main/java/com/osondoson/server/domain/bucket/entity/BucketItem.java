package com.osondoson.server.domain.bucket.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Table;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * 가족 버킷리스트 한 줄. 함께할 사람, 나도, 한마디는 따로 테이블에 두고 id로만 잇는다.
 * 해냈어요 사진은 앨범 사진으로 올리고 bucket_photo로 잇는다.
 */
@Entity
@Table(name = "bucket_item")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class BucketItem extends UuidEntity {

  public static final int TITLE_MAX_LENGTH = 40;
  public static final int WHEN_NOTE_MAX_LENGTH = 20;
  public static final int DONE_NOTE_MAX_LENGTH = 300;

  @Column(nullable = false)
  private UUID familyId;

  @Column(nullable = false)
  private UUID proposerId;

  @Column(nullable = false, length = TITLE_MAX_LENGTH)
  private String title;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 12)
  private BucketWhen whenKind;

  /** "2027년 여름"처럼 직접 쓴 때. 있으면 앱은 whenKind 대신 이 말을 보여 준다. */
  @Column(length = WHEN_NOTE_MAX_LENGTH)
  private String whenNote;

  private LocalDate doneOn;

  @Column(length = DONE_NOTE_MAX_LENGTH)
  private String doneNote;

  private UUID doneBy;

  @Column(nullable = false)
  private Instant createdAt;

  @Column(nullable = false)
  private Instant updatedAt;

  /** 새 버킷. 칸 채우기는 update와 같아서 update를 부른다. */
  public static BucketItem propose(
      UUID familyId, UUID proposerId, String title, BucketWhen whenKind, String whenNote, Instant now) {
    BucketItem item = new BucketItem();
    item.familyId = familyId;
    item.proposerId = proposerId;
    item.createdAt = now;
    item.update(title, whenKind, whenNote, now);
    return item;
  }

  /** 제목과 때를 바꾼다. */
  public void update(String title, BucketWhen whenKind, String whenNote, Instant now) {
    this.title = title;
    this.whenKind = whenKind;
    this.whenNote = whenNote;
    this.updatedAt = now;
  }

  /** 해냈어요. 누가 눌렀는지, 언제 해냈는지(날짜만), 한마디를 남긴다. doneOn이 차 있으면 해낸 버킷이다. */
  public void complete(UUID userId, LocalDate doneOn, String doneNote, Instant now) {
    this.doneBy = userId;
    this.doneOn = doneOn;
    this.doneNote = doneNote;
    this.updatedAt = now;
  }

  public boolean isDone() {
    return doneOn != null;
  }

  /** 올린 사람인지. 고치기와 지우기 권한에 쓴다. */
  public boolean isProposedBy(UUID userId) {
    return proposerId.equals(userId);
  }
}
