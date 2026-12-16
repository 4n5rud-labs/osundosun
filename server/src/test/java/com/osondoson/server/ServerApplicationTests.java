package com.osondoson.server;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.testcontainers.junit.jupiter.Testcontainers;

/**
 * 실제 PostgreSQL(Testcontainers)로 Flyway 마이그레이션과 JPA 매핑(ddl-auto=validate)까지 확인한다.
 * Docker가 없으면 건너뛴다.
 */
@SpringBootTest(properties = {
    "rate-limit.enabled=false",
    "auth.jwt.secret=test-secret-test-secret-test-secret!!",
    "memo.encryption-key=dGVzdC1vbmx5LW1lbW8ta2V5LTAxMjM0NTY3ODlhYmM=",
    "storage.type=fake",
    "push.type=log"
})
@Import(TestcontainersConfiguration.class)
@Testcontainers(disabledWithoutDocker = true)
class ServerApplicationTests {

  @Test
  void contextLoads() {
  }

}
