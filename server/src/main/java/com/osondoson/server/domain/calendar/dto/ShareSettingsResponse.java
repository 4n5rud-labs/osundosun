package com.osondoson.server.domain.calendar.dto;

import com.osondoson.server.domain.calendar.entity.ShareVisibility;
import java.util.List;

public record ShareSettingsResponse(ShareVisibility visibility, List<Calendar> calendars) {

  public record Calendar(String deviceCalendarId, String name, String source, boolean shared) {
  }
}
