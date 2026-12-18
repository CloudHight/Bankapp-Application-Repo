# DBA-50 Post-Incident & Controlled Failure Testing Report

- **Date (UTC):** 2026-12-17
- **Region:** `eu-west-3`
- **Environment:** Team 11 Digital Banking (`team11-bankapp-db`, `team11-docker-server`, `team11-sonarqube-sg`)
- **Evidence Directory:** `~/dba50-evidence/`

---

## 1. Executive Summary

Three controlled fault-injection scenarios were executed against AWS infrastructure in `eu-west-3` to validate resilience, recovery objectives, and operational readiness:

1. **Scenario 1 - Database Unavailability (Multi-AZ RDS Failover):** Passed (`95s` RTO vs. `300s` target).
2. **Scenario 2 - Application Host Crash (Controlled EC2 Reboot):** Passed (`18s` RTO vs. `120s` target).
3. **Scenario 3 - Network / Security Group Block (ALB-to-SonarQube Ingress Rule):** Passed (`11s` RTO vs. `60s` target).

---

## 2. Scenario Details, Recovery Procedures & RTO Comparison

| Scenario | Target Resource | Fault Injected | Expected Outcome | Recovery Procedure | Target RTO | Actual RTO | Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **1. DB Failover** | `team11-bankapp-db` (RDS MySQL, Multi-AZ) | Forced Multi-AZ failover (`aws rds reboot-db-instance --force-failover`) | Automatic failover to standby AZ (`eu-west-3b` -> `eu-west-3a`) with endpoint preserved | Automated RDS Multi-AZ failover; poll until `DBInstanceStatus=available` and verify AZ settlement | `300s` (5m) | `95s` (1m 35s) | Pass |
| **2. App Crash** | `team11-docker-server` (`i-0b1e5ee883d80136a`) | Controlled host reboot (`aws ec2 reboot-instances`) | Host restarts cleanly and returns to `running` with `ok` system and instance status checks | Automated EC2 reboot recovery; poll `describe-instance-status` until `running` + `ok/ok` | `120s` (2m) | `18s` | Pass |
| **3. SG / Network Block** | `team11-sonarqube-sg` (`sg-02014fa55ee7ff5b7`) | Revoked `tcp/9000` ingress from ALB SG `sg-0b23f91d619a83161` | Traffic from ALB SG to SonarQube port `9000` is blocked, then restored | Re-authorize ingress rule (`tcp/9000` from `sg-0b23f91d619a83161`) via script/trap and verify rule presence | `60s` (1m) | `11s` | Pass |

---

## 3. Data Integrity & Post-Recovery Verification

- **RDS Failover & AZ Settlement:** Confirmed `team11-bankapp-db` transitioned from primary `eu-west-3b` (secondary `eu-west-3a`) to primary `eu-west-3a` (secondary `eu-west-3b`) while retaining endpoint `team11-bankapp-db.cnqyqqikwl9f.eu-west-3.rds.amazonaws.com` and returning to `available`.
- **Snapshot Baseline:** Verified manual snapshot `team11-bankapp-db-manual-20261216-1859` (`2026-12-16T18:00:01Z`, MySQL `8.4.11`) remains in `available` status.
- **App Host & Security Group:** Verified `i-0b1e5ee883d80136a` returned to `running` (`SystemStatus=ok`, `InstanceStatus=ok`) and `sg-02014fa55ee7ff5b7` restored `tcp/9000` from `sg-0b23f91d619a83161` alongside `tcp/22` from `sg-085961bc4b57f1b8f`.
- **Evidence Artifacts:**
  - Scripts: `scripts/scenario1-rds-failover.sh`, `scripts/scenario2-app-crash.sh`, `scripts/scenario3-sg-block.sh`
  - Logs: `logs/baseline-rds.txt`, `logs/baseline-snapshot.txt`, `logs/scenario1-rds-failover.log`, `logs/scenario1-data-integrity.txt`, `logs/scenario2-app-crash.log`, `logs/scenario3-sg-block.log`
  - Screenshots: `screenshots/scenario1-rds-events.png`, `screenshots/scenario2-app-recovered.png`, `screenshots/scenario3-sg-block.png`

---

## 4. Causes, Failure Modes & Observations

- **RDS Failover:** Forced failover caused brief database unavailability while promoting the standby instance and updating DNS/endpoint routing. Note that CLI polling observed `az=eu-west-3b` at `18:41:20Z` before a subsequent check confirmed `AZ=eu-west-3a`, showing brief read-after-write/metadata lag during state transitions.
- **Application Host Crash:** Rebooting the EC2 instance temporarily interrupts local container/service execution until the OS and services finish booting; automated container restart policies and health checks are essential so workloads come back without manual intervention. This measured host recovery only (EC2 status ok/ok), and application-level recovery will be verified once the app is deployed (DBA-37).
- **Security Group Drift / Block:** Removing an ingress rule immediately severs allowed traffic paths (such as ALB health checks and UI traffic on port `9000`), causing outages even when underlying compute and services are healthy.

---

## 5. Actionable Improvements

1. **Automated Drift Detection & IaC Enforcement:** Keep security group rules (such as `team11-sonarqube-sg`) managed exclusively in Terraform/IaC and run drift checks to catch unauthorized or accidental rule removals.
2. **Application-Level Health & Reconnect Testing:** Once bastion SSH access is available, pair infrastructure recovery checks with application-layer health probes and database connection/query verification after failover.
3. **Alerting & Runbook Integration:** Attach CloudWatch alarms for RDS failover events, EC2 status check failures, and ALB unhealthy targets to the team incident runbook.
