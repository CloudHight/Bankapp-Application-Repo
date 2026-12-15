package com.motivalogic.bankapp.web;

import java.util.Map;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * Controlled failure endpoint used to demonstrate observability.
 *
 * <p>Only exists when {@code bankapp.demo.failure-enabled=true}. It is disabled
 * by default and must never be enabled in production. Requests produce real
 * 5xx responses and log errors so they are visible in metrics, logs, and the
 * dashboard.</p>
 */
@RestController
@RequestMapping("/api/v1/demo")
@ConditionalOnProperty(name = "bankapp.demo.failure-enabled", havingValue = "true")
public class ObservabilityDemoController {

    private static final Logger log = LoggerFactory.getLogger(ObservabilityDemoController.class);

    @GetMapping("/failure")
    public ResponseEntity<Map<String, Object>> failure(
            @RequestParam(defaultValue = "500") int status) {
        log.error("Controlled {} failure triggered for observability demonstration", status);
        if (status == 503) {
            return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE)
                    .body(Map.of("error", "Controlled 503 failure for observability demo"));
        }
        return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR)
                .body(Map.of("error", "Controlled 500 failure for observability demo"));
    }
}
