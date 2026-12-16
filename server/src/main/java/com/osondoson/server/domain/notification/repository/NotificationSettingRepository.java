package com.osondoson.server.domain.notification.repository;

import com.osondoson.server.domain.notification.entity.NotificationSetting;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface NotificationSettingRepository extends JpaRepository<NotificationSetting, UUID> {
}
