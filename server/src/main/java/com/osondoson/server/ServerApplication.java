package com.osondoson.server;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

/**
 * 서버 진입점.
 * @ConfigurationPropertiesScan은 각 도메인의 *Properties 레코드(JwtProperties, StorageProperties, PushProperties,
 * LegalProperties, AppReleaseProperties 등)를 따로 @EnableConfigurationProperties로 등록하지 않아도 빈으로 만들기 위해 붙였다.
 * 전체 구조 설명은 server/ARCHITECTURE.md를 본다.
 */
@SpringBootApplication
@ConfigurationPropertiesScan
public class ServerApplication {

  public static void main(String[] args) {
    SpringApplication.run(ServerApplication.class, args);
  }

}
