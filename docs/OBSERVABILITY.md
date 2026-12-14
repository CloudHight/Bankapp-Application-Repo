# BankApp observability runbook

## Purpose

This runbook explains how to determine whether BankApp is healthy, how to inspect
request/JVM metrics, and how to demonstrate a controlled failure in the
CloudWatch dashboard.

The application exposes Spring Boot Actuator endpoints and publishes Micrometer
metrics to Amazon CloudWatch. The dashboard is defined in
`terraform/application/dashboard.json.tpl` and created by
`terraform/application/observability.tf`.

## Health semantics

| Endpoint | Meaning | Used by |
|---|---|---|
| `/actuator/health/liveness` | The JVM/application process is alive. It includes only `livenessState`. A failure means the process should be restarted. | Container/platform liveness checks |
| `/actuator/health/readiness` | The application can serve traffic. It includes `readinessState` and the `db` health indicator. A failure means the load balancer should stop sending requests without necessarily restarting the process. | ALB target group health check |
| `/actuator/health` | Combined health, including the configured groups. | Operators and smoke tests |

The application Terraform target group uses `/actuator/health/readiness` with
`matcher = 200`, so an unhealthy database removes the target from the load
balancer instead of causing a restart loop.

### Why liveness includes only `livenessState`

Liveness must not depend on the database. A database outage should make the
instance unready, not trigger a restart. Readiness includes `db`, so it fails
when the database is unreachable and recovers when connectivity returns.

## Metrics security

`/actuator/health/**` is public so load-balancer probes do not need credentials.
All other Actuator endpoints, including `/actuator/metrics`,
`/actuator/prometheus`, and `/actuator/info`, require HTTP Basic authentication
with a dedicated monitoring user.

Health responses are intentionally minimal: production sets
`management.endpoint.health.show-details: never`, so `/actuator/health` and its
probe groups return only the status, not component or database details.

- Username/password come from `ACTUATOR_USERNAME` and `ACTUATOR_PASSWORD`.
- Defaults are for local development only: `monitor` / `monitor-local-only`.
- The `prod` profile requires `ACTUATOR_USERNAME` and `ACTUATOR_PASSWORD`;
  there is no fallback, so a misconfigured production deployment fails fast
  instead of starting with a known password.
- In the application Terraform stack, the credentials are generated as a
  Secrets Manager secret (`<environment>/monitoring`) and injected into the
  container environment. The instance role can read only that secret.
- Actuator endpoints are not proxied publicly. The ALB forwards application
  traffic, and the application enforces the monitoring credentials.

Example:

```bash
curl -u "$ACTUATOR_USERNAME:$ACTUATOR_PASSWORD" \
  https://<app-host>/actuator/metrics/http.server.requests
```

## Metrics exported to CloudWatch

Namespace: `BankApp/Application`. Common dimensions include `application` and
`environment` (from `APP_ENVIRONMENT`). The application also tags metrics with
HTTP method, URI, status, and outcome.

| Concern | Metric names | Dashboard widget |
|---|---|---|
| Request rate | `http.server.requests.count` | Request rate (requests/min) |
| Error rate | `http.server.requests.count` filtered by `outcome=SERVER_ERROR` | 5xx error rate (%) |
| Latency | `http.server.requests.avg`, `http.server.requests.percentile.value` (`phi=0.95`, `phi=0.99`) | Request latency (ms) |
| JVM memory | `jvm.memory.used.value`, `jvm.memory.max.value` with `area=heap` | JVM heap memory (bytes) |
| JVM CPU | `process.cpu.usage.value`, `system.cpu.usage.value` | CPU usage |
| JVM threads | `jvm.threads.live.value` | JVM live threads |
| Connection pool | `hikaricp.connections.active.value`, `pending`, `timeout.count` | HikariCP connections |
| Load balancer health | `AWS/ApplicationELB HealthyHostCount`, `HTTPCode_Target_5XX_Count` | ALB healthy targets and 5xx |
| Alarms | healthy hosts, target 5xx, ASG capacity, RDS CPU/storage | Alarm status |

The CloudWatch exporter is enabled only in the `prod` profile:

```yaml
management:
  metrics:
    export:
      cloudwatch:
        enabled: true
        namespace: ${CLOUDWATCH_NAMESPACE:BankApp/Application}
        step: ${CLOUDWATCH_STEP:1m}
```

Credentials come from the instance profile through the AWS SDK default
provider chain. The instance role has `cloudwatch:PutMetricData`. No AWS access
keys are stored in the application or container.

## Dashboard

The Terraform-created dashboard is named `<project>-<environment>-observability`.
Its URL is available as the `dashboard_url` Terraform output.

For local verification before the application stack is deployed, a demo
namespace (`BankApp/ObservabilityDemo`) and a dashboard named
`BankApp-Observability-Demo` were created. The dashboard uses the same JSON
definition as the Terraform resource.

## Controlled failure demonstration

A controlled failure endpoint exists only when
`bankapp.demo.failure-enabled=true`:

```text
GET /api/v1/demo/failure?status=500
GET /api/v1/demo/failure?status=503
```

It is disabled in production. To demonstrate the failure locally:

1. Start the application with the property enabled:

   ```bash
   BANKAPP_DEMO_FAILURE_ENABLED=true \
   ACTUATOR_PASSWORD=local-monitor-pass \
   java -jar target/bankapp.jar
   ```

   For CloudWatch publishing, use the `prod` profile and set
   `MANAGEMENT_METRICS_EXPORT_CLOUDWATCH_ENABLED=true`,
   `MANAGEMENT_METRICS_EXPORT_CLOUDWATCH_NAMESPACE=BankApp/ObservabilityDemo`,
   and `MANAGEMENT_METRICS_EXPORT_CLOUDWATCH_STEP=10s`.

2. Generate normal traffic:

   ```bash
   for i in $(seq 1 40); do
     curl -sS -o /dev/null http://localhost:8080/api/v1/customers
   done
   ```

3. Generate controlled failures:

   ```bash
   for i in $(seq 1 15); do
     curl -sS -o /dev/null "http://localhost:8080/api/v1/demo/failure?status=500"
   done
   for i in $(seq 1 10); do
     curl -sS -o /dev/null "http://localhost:8080/api/v1/demo/failure?status=503"
   done
   ```

4. In the dashboard, verify:
   - Request rate increases.
   - 5xx error rate rises and then falls.
   - Latency shows the request activity.
   - JVM heap, CPU, and thread widgets remain populated.

5. Confirm the 5xx responses in the application logs and in the
   `http.server.requests.count` metric with `outcome=SERVER_ERROR`.

## Verified evidence

Observed during local verification on 2026-12-14:

- `/actuator/health`, `/actuator/health/liveness`, and
  `/actuator/health/readiness` returned `200` and `UP`.
- `/actuator/metrics` returned `401` without credentials and `200` with the
  monitoring user.
- Request metrics included `200`, `500`, and `503` series, with request counts,
  total time, max latency, p95/p99 percentiles, and JVM metrics.
- CloudWatch contained the exported `http.server.requests.*`, `jvm.*`,
  `process.cpu.usage.value`, and HikariCP metrics.
- Sample metric values from the controlled-failure window:
  - Requests/min: `41` in the failure minute, `1` in the following minute.
  - 5xx/min: `16` in the failure minute.
  - 5xx percentage: approximately `39%` during the failure window.
  - Average latency: up to `47.46 ms` in the sampled window.
  - p95 latency: up to `184.55 ms` in the sampled window.
  - JVM heap used: approximately `64.7 MB` to `114.4 MB` in samples.

## Troubleshooting

- **No data in dashboard:** confirm the namespace matches
  `CLOUDWATCH_NAMESPACE`, the environment dimension matches `APP_ENVIRONMENT`,
  and the instance role can call `cloudwatch:PutMetricData`.
- **401 on metrics:** use the monitoring credentials, not the application
  database credentials. Health probes remain public.
- **Readiness is DOWN:** check the `db` health indicator and RDS/security-group
  connectivity. Liveness should remain UP; do not restart solely for a database
  outage.
- **No metrics after a failure:** wait at least one export interval
  (`CLOUDWATCH_STEP`, default 1 minute) and confirm the failure traffic was
  generated against the same application/environment dimensions.
