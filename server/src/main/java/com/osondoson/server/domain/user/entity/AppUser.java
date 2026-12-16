package com.osondoson.server.domain.user.entity;

import com.osondoson.server.global.entity.UuidEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Table;
import java.time.Instant;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/**
 * 우리 서비스의 사용자 한 명. 소셜 계정과의 연결은 UserIdentity에 따로 둔다(한 사람이 구글과 카카오를 둘 다 연결할 여지를 남기려고).
 * name은 본인 실명이고, 가족이 부르는 이름(호칭)은 family의 MemberNickname에 보는 사람마다 따로 있다.
 */
@Entity
@Table(name = "app_user")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class AppUser extends UuidEntity {

  public static final int NAME_MAX_LENGTH = 50;

  @Column(length = NAME_MAX_LENGTH)
  private String name;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 20)
  private UserStatus status;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 10)
  private MascotColor color;

  private Instant withdrawnAt;

  @Column(nullable = false)
  private Instant createdAt;

  @Column(nullable = false)
  private Instant updatedAt;

  /** 첫 로그인 때 AuthService가 만든다. 이름은 아직 없고, 색은 기본 MINT로 시작한다. */
  public static AppUser createForOnboarding(Instant now) {
    AppUser user = new AppUser();
    user.status = UserStatus.ONBOARDING;
    user.color = MascotColor.MINT;
    user.createdAt = now;
    user.updatedAt = now;
    return user;
  }

  /**
   * 온보딩 중인 사용자는 이름을 정하는 순간 가입이 끝난 것으로 본다.
   */
  public void updateName(String name, Instant now) {
    this.name = name;
    if (status == UserStatus.ONBOARDING) {
      this.status = UserStatus.ACTIVE;
    }
    this.updatedAt = now;
  }

  /** 마스코트 몸 색을 바꾼다. 내 프로필 화면에서 고른다. */
  public void changeColor(MascotColor color, Instant now) {
    this.color = color;
    this.updatedAt = now;
  }

  /**
   * 같은 소셜 계정으로 다시 로그인하면 새 사용자로 가입된다(신원 줄을 지우므로). 이 줄은 되살리지 않는다.
   */
  public void withdraw(Instant now) {
    this.name = null;
    this.status = UserStatus.WITHDRAWN;
    this.withdrawnAt = now;
    this.updatedAt = now;
  }

  /** 운영자가 막은 계정인지. 로그인 때 확인한다. */
  public boolean isDisabled() {
    return status == UserStatus.DISABLED;
  }

  /** 탈퇴한 계정인지. 가족 목록이나 알림 글에서 이름 대신 "탈퇴한 가족"으로 보여 줄 때 쓴다. */
  public boolean isWithdrawn() {
    return status == UserStatus.WITHDRAWN;
  }
}
