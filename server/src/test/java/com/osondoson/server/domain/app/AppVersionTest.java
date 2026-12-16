package com.osondoson.server.domain.app;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

class AppVersionTest {

  @Test
  void comparesNumerically() {
    assertThat(AppVersion.isOlder("1.2.9", "1.10.0")).isTrue();
    assertThat(AppVersion.isOlder("1.10.0", "1.2.9")).isFalse();
    assertThat(AppVersion.compare("1.2", "1.2.0")).isZero();
    assertThat(AppVersion.compare("1.2.0+15", "1.2.0")).isZero();
    assertThat(AppVersion.isOlder("1.0.0-beta", "1.0.1")).isTrue();
  }
}
