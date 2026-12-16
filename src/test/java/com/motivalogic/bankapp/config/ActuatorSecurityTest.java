package com.motivalogic.bankapp.config;
 
import static org.assertj.core.api.Assertions.assertThat;
 
import org.junit.jupiter.api.Test;

import org.springframework.beans.factory.annotation.Autowired;

import org.springframework.boot.resttestclient.TestRestTemplate;

import org.springframework.boot.resttestclient.autoconfigure.AutoConfigureTestRestTemplate;

import org.springframework.boot.test.context.SpringBootTest;

import org.springframework.http.HttpStatus;

import org.springframework.http.ResponseEntity;

import org.springframework.test.context.ActiveProfiles;
 
// Checks that health is public and all other actuator endpoints need the monitor login (DBA-61)

@SpringBootTest(

        webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,

        properties = {

                "bankapp.actuator.username=test-monitor",

                "bankapp.actuator.password=test-only-pass"

        })

@AutoConfigureTestRestTemplate

@ActiveProfiles("test")

class ActuatorSecurityTest {
 
    @Autowired

    private TestRestTemplate rest;
 
    @Test

    void healthIsPublic() {

        ResponseEntity<String> response = rest.getForEntity("/actuator/health", String.class);

        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);

    }
 
    @Test

    void livenessIsPublic() {

        ResponseEntity<String> response = rest.getForEntity("/actuator/health/liveness", String.class);

        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);

    }
 
    @Test

    void metricsWithoutLoginIsBlocked() {

        ResponseEntity<String> response = rest.getForEntity("/actuator/metrics", String.class);

        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);

    }
 
    @Test

    void metricsWithWrongPasswordIsBlocked() {

        ResponseEntity<String> response = rest.withBasicAuth("test-monitor", "wrong-password")

                .getForEntity("/actuator/metrics", String.class);

        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.UNAUTHORIZED);

    }
 
    @Test

    void metricsWithMonitorLoginIsAllowed() {

        ResponseEntity<String> response = rest.withBasicAuth("test-monitor", "test-only-pass")

                .getForEntity("/actuator/metrics", String.class);

        assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);

    }

}
 