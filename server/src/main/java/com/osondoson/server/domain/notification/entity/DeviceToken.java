package com.osondoson.server.domain.notification.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** 쓰기는 upsert 쿼리로만 하고 엔티티는 읽기용이다. */
@Entity
@Table(name = "device_token")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class DeviceToken {

  @Id
  private UUID id;

  @Column(nullable = false)
  private UUID userId;

  @Column(nullable = false, length = 100)
  private String deviceId;

  @Column(nullable = false, length = 512)
  private String token;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 10)
  private DevicePlatform platform;

  @Column(nullable = false)
  private Instant updatedAt;
}
