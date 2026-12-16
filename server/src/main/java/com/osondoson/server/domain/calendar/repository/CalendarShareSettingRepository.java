package com.osondoson.server.domain.calendar.repository;

import com.osondoson.server.domain.calendar.entity.CalendarShareSetting;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CalendarShareSettingRepository extends JpaRepository<CalendarShareSetting, UUID> {

  /** 여러 사람의 공개 범위(제목까지, 바쁨만). 가족 캘린더에 개인 일정을 섞을 때 쓴다. */
  List<CalendarShareSetting> findAllByUserIdIn(Collection<UUID> userIds);
}
