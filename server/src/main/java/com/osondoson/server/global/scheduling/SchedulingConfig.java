package com.osondoson.server.global.scheduling;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Configuration;
import org.springframework.scheduling.annotation.EnableScheduling;

/**
 * 스케줄링을 켠다. 언제 무엇이 도는지는 같은 폴더의 ScheduledJobs 한 파일에 모여 있다.
 * 통합 테스트는 scheduling.enabled=false로 끄고, 각 도메인의 *Job.runAt에 시각을 넣어 직접 부른다.
 */
@Configuration
@EnableScheduling
@ConditionalOnProperty(name = "scheduling.enabled", havingValue = "true", matchIfMissing = true)
public class SchedulingConfig {
}
