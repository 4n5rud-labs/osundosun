package com.osondoson.server.domain.family.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * 사용자와 가족의 연결. (familyId, userId)마다 한 줄이고, 나갔다가 다시 들어오면 같은 줄을 되살린다.
 * 연관 매핑 없이 id만 들고, 화면에 필요한 조합은 조회 쿼리에서 만든다.
 */
@Entity
@Table(
    name = "family_member",
    uniqueConstraints = @UniqueConstraint(columnNames = {"family_id", "user_id"}))
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class FamilyMember extends UuidEntity {

  @Column(nullable = false)
  private UUID familyId;

  @Column(nullable = false)
  private UUID userId;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 10)
  private FamilyRole role;

  @Column(nullable = false)
  private Instant joinedAt;

  /** 나가기, 내보내기, 탈퇴 시각. 비어 있으면 지금 구성원이다. */
  private Instant leftAt;

  /** 내보낸 사람. 스스로 나갔으면 비어 있다. */
  private UUID removedBy;

  /** 들어올 때 쓴 초대 링크. 가족을 만든 사람은 비어 있다. */
  private UUID inviteId;

  /** 가족을 만든 사람의 줄. FamilyService.create가 만든다. */
  public static FamilyMember owner(UUID familyId, UUID userId, Instant now) {
    return join(familyId, userId, FamilyRole.OWNER, now);
  }

  /** 초대 링크로 처음 들어온 사람의 줄. 어떤 링크로 들어왔는지 남겨 초대 화면의 "이 링크로 들어온 가족" 목록에 쓴다. */
  public static FamilyMember member(UUID familyId, UUID userId, UUID inviteId, Instant now) {
    FamilyMember member = join(familyId, userId, FamilyRole.MEMBER, now);
    member.inviteId = inviteId;
    return member;
  }

  private static FamilyMember join(UUID familyId, UUID userId, FamilyRole role, Instant now) {
    FamilyMember member = new FamilyMember();
    member.familyId = familyId;
    member.userId = userId;
    member.role = role;
    member.joinedAt = now;
    return member;
  }

  /** 스스로 나갔다. 줄을 지우지 않는 이유: 그 사람이 올린 사진과 댓글이 남아 있고, 다시 들어오면 같은 줄을 되살린다. */
  public void leave(Instant now) {
    this.leftAt = now;
    this.removedBy = null;
  }

  /** 만든 사람이 내보냈다. 누가 내보냈는지 남긴다. */
  public void removeBy(UUID removerId, Instant now) {
    this.leftAt = now;
    this.removedBy = removerId;
  }

  /** 만든 사람에게 내보내져 나간 상태인지. FamilyInviteService.accept가 예전 링크로 돌아오는 것을 막을 때 본다. */
  public boolean isRemoved() {
    return leftAt != null && removedBy != null;
  }

  /** 나갔던 사람이 다시 초대받아 들어올 때. 역할은 늘 MEMBER로 돌아온다. */
  public void rejoin(UUID inviteId, Instant now) {
    this.inviteId = inviteId;
    this.role = FamilyRole.MEMBER;
    this.joinedAt = now;
    this.leftAt = null;
    this.removedBy = null;
  }

  /** 만든 사람이 나가면 가장 먼저 들어온 구성원이 넘겨받는다(FamilyService.leave). */
  public void promoteToOwner() {
    this.role = FamilyRole.OWNER;
  }

  /** 나가는 OWNER의 역할을 먼저 내린다. 가족마다 OWNER가 하나뿐이라는 부분 유니크 인덱스와 부딪히지 않게 하려는 것이다. */
  public void demoteToMember() {
    this.role = FamilyRole.MEMBER;
  }

  public boolean isActive() {
    return leftAt == null;
  }

  public boolean isOwner() {
    return role == FamilyRole.OWNER;
  }
}
