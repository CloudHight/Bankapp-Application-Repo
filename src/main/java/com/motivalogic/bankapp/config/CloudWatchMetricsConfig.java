package com.motivalogic.bankapp.config;

import io.micrometer.cloudwatch2.CloudWatchConfig;
import io.micrometer.cloudwatch2.CloudWatchMeterRegistry;
import io.micrometer.core.instrument.Clock;
import java.util.Map;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import software.amazon.awssdk.regions.Region;
import software.amazon.awssdk.services.cloudwatch.CloudWatchAsyncClient;

/**
 * Publishes Micrometer meters to Amazon CloudWatch when
 * {@code management.metrics.export.cloudwatch.enabled=true} (prod profile).
 *
 * <p>Credentials come from the application's instance profile. Common tags
 * configured under {@code management.metrics.tags} become CloudWatch
 * dimensions, so dashboards can filter by application and environment.</p>
 */
@Configuration
@ConditionalOnProperty(name = "management.metrics.export.cloudwatch.enabled", havingValue = "true")
public class CloudWatchMetricsConfig {

    @Bean
    public CloudWatchAsyncClient cloudWatchAsyncClient(
            @Value("${AWS_REGION:eu-west-3}") String region) {
        return CloudWatchAsyncClient.builder()
                .region(Region.of(region))
                .build();
    }

    @Bean
    public CloudWatchMeterRegistry cloudWatchMeterRegistry(
            CloudWatchConfig cloudWatchConfig, CloudWatchAsyncClient client) {
        return new CloudWatchMeterRegistry(cloudWatchConfig, Clock.SYSTEM, client);
    }

    @Bean
    public CloudWatchConfig cloudWatchConfig(
            @Value("${management.metrics.export.cloudwatch.namespace}") String namespace,
            @Value("${management.metrics.export.cloudwatch.step:1m}") String step) {
        Map<String, String> config = Map.of(
                "cloudwatch.namespace", namespace,
                "cloudwatch.step", step,
                "cloudwatch.enabled", "true");

        return key -> config.get(key);
    }
}
