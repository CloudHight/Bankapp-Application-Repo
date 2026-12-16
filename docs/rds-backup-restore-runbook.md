# BankApp RDS Backup & Restore Runbook

## Overview
- **Database Instance:** `team11-bankapp-db` (MySQL `8.4`, `eu-west-3`, Multi-AZ, private subnets, encrypted, TLS enforced)
- **Isolated Restore Instance:** `team11-bankapp-db-restore-test` (`db.t3.micro`, single-AZ, private subnets, no public access)
- **Monitoring & Alerting:** CloudWatch alarms (`high-cpu`, `low-free-storage`, `low-freeable-memory`, `high-connections`, and `high-write-latency` with configurable `write_latency_alarm_threshold`) targeting `aws_db_instance.bankapp.identifier` in `eu-west-3`, publishing to SNS topic `team11-bankapp-rds-alerts` subscribed to `<ALERT_EMAIL>`

## RPO & RTO
- **RPO:**
  - **Automated Backups / Point-in-Time Recovery (PITR):** Approximately `5 minutes`.
  - **Manual Snapshot (`team11-bankapp-db-manual-20261216-1859`):** `2026-12-16T18:00:01.136000+00:00`.
- **RTO:** `4m 51s` restore wait time from starting restore of `team11-bankapp-db-manual-20261216-1859` to instance `available` at `2026-12-16T18:14:54Z`.

---

## 1. Create a Manual Snapshot

```bash
export AWS_PROFILE=team11
SNAPSHOT_ID="team11-bankapp-db-manual-$(date +%Y%m%d-%H%M)"

aws rds create-db-snapshot \
  --db-instance-identifier team11-bankapp-db \
  --db-snapshot-identifier "$SNAPSHOT_ID" \
  --region eu-west-3

aws rds wait db-snapshot-available \
  --db-snapshot-identifier "$SNAPSHOT_ID" \
  --region eu-west-3

aws rds describe-db-snapshots \
  --db-snapshot-identifier "$SNAPSHOT_ID" \
  --region eu-west-3 \
  --query 'DBSnapshots[].{SnapshotId:DBSnapshotIdentifier,Status:Status,Encrypted:Encrypted,CreatedUTC:SnapshotCreateTime}' \
  --output table
  ```

## 2. Restore to an Isolated Test Instance
```Bash
TEST_DB_ID="team11-bankapp-db-restore-test"
RDS_SG_ID=$(terraform -chdir=terraform/rds output -raw rds_security_group_id)

START_EPOCH=$(date +%s)
START_UTC=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
echo "Restore started at (UTC): $START_UTC"

aws rds restore-db-instance-from-db-snapshot \
  --db-instance-identifier "$TEST_DB_ID" \
  --db-snapshot-identifier "$SNAPSHOT_ID" \
  --db-instance-class db.t3.micro \
  --db-subnet-group-name team11-bankapp-db-subnet-group \
  --vpc-security-group-ids "$RDS_SG_ID" \
  --db-parameter-group-name team11-bankapp-mysql8-4-params \
  --no-multi-az \
  --no-publicly-accessible \
  --region eu-west-3

aws rds wait db-instance-available \
  --db-instance-identifier "$TEST_DB_ID" \
  --region eu-west-3

END_EPOCH=$(date +%s)
END_UTC=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
WAIT_SEC=$((END_EPOCH - START_EPOCH))

echo "Restore available at (UTC): $END_UTC"
echo "Restore wait time: $((WAIT_SEC / 60))m$((WAIT_SEC % 60))s"

RESTORE_ENDPOINT=$(aws rds describe-db-instances \
  --db-instance-identifier "$TEST_DB_ID" \
  --region eu-west-3 \
  --query 'DBInstances[0].Endpoint.Address' \
  --output text)

echo "Restore endpoint: $RESTORE_ENDPOINT"

aws rds describe-db-instances \
  --db-instance-identifier "$TEST_DB_ID" \
  --region eu-west-3 \
  --query 'DBInstances[].{Id:DBInstanceIdentifier,Status:DBInstanceStatus,Class:DBInstanceClass,MultiAZ:MultiAZ,Public:PubliclyAccessible,Endpoint:Endpoint.Address}' \
  --output table
  ```

## 3. Verify Database Connectivity & Schema
```Bash
aws secretsmanager get-secret-value \
  --secret-id "team11/rds/bankapp-credentials" \
  --region eu-west-3 \
  --query 'SecretString' \
  --output text
  ```
#### Connect from the Bastion over TLS to $RESTORE_ENDPOINT:
```Bash
mysql -h "$RESTORE_ENDPOINT" \
  -P 3306 \
  -u "<DB_USERNAME>" \
  -p \
  --ssl-mode=REQUIRED \
  -e "
SHOW DATABASES;
USE bankapp;
SHOW TABLES;
SELECT @@require_secure_transport;
"
```

## 4. Clean Up Temporary Test Instance
```Bash
aws rds delete-db-instance \
  --db-instance-identifier "$TEST_DB_ID" \
  --skip-final-snapshot \
  --region eu-west-3

aws rds wait db-instance-deleted \
  --db-instance-identifier "$TEST_DB_ID" \
  --region eu-west-3
  ```