package com.osondoson.server.domain.notification.repository;

import jakarta.persistence.Column;
import jakarta.persistence.Embeddable;
import jakarta.persistence.EmbeddedId;
import jakarta.persistence.Entity;
import jakarta.persistence.Table;
import java.io.Serializable;
import java.time.LocalDate;
import java.util.UUID;
import lombok.AccessLevel;
import lombok.NoArgsConstructor;

/** notification_daily_run 매핑. 리포지토리를 만들려고만 둔다. */
@Entity
@Table(name = "notification_daily_run")
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class DailyRunMarker {

  @EmbeddedId
  private Key key;

  @Embeddable
  @NoArgsConstructor(access = AccessLevel.PROTECTED)
  public static class Key implements Serializable {

    @Column(nullable = false)
    private UUID familyId;

    @Column(nullable = false, length = 20)
    private String kind;

    @Column(nullable = false)
    private LocalDate day;

    @Override
    public boolean equals(Object other) {
      if (!(other instanceof Key that)) {
        return false;
      }
      return familyId.equals(that.familyId) && kind.equals(that.kind) && day.equals(that.day);
    }

    @Override
    public int hashCode() {
      return java.util.Objects.hash(familyId, kind, day);
    }
  }
}
