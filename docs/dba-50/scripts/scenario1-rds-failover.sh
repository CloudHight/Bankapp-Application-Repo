#!/usr/bin/env bash
set -euo pipefail

REGION="eu-west-3"
DB_ID="team11-bankapp-db"
LOG_FILE="$HOME/dba50-evidence/logs/scenario1-rds-failover.log"

mkdir -p "$(dirname "$LOG_FILE")"
exec > >(tee -a "$LOG_FILE") 2>&1

echo "========================================"
echo "DBA-50 Scenario 1: RDS Multi-AZ Failover"
echo "DB ID: $DB_ID | Region: $REGION"
echo "========================================"

echo "[PRE-CHECK] Current state:"
aws rds describe-db-instances \
  --region "$REGION" \
  --db-instance-identifier "$DB_ID" \
  --query 'DBInstances[0].{Status:DBInstanceStatus,AZ:AvailabilityZone,SecondaryAZ:SecondaryAvailabilityZone,Endpoint:Endpoint.Address}' \
  --output table

START_EPOCH=$(date -u +%s)
START_TIME=$(date -u +%Y-%m-%dT%H:%M:%SZ)
echo "[START] Triggering --force-failover at $START_TIME"

aws rds reboot-db-instance \
  --region "$REGION" \
  --db-instance-identifier "$DB_ID" \
  --force-failover > /dev/null

echo "[POLL] Waiting for $DB_ID to become available in new AZ..."
sleep 15
while true; do
  STATUS=$(aws rds describe-db-instances --region "$REGION" --db-instance-identifier "$DB_ID" --query 'DBInstances[0].DBInstanceStatus' --output text)
  AZ=$(aws rds describe-db-instances --region "$REGION" --db-instance-identifier "$DB_ID" --query 'DBInstances[0].AvailabilityZone' --output text)
  echo "  $(date -u +%H:%M:%SZ) | status=$STATUS | az=$AZ"
  if [ "$STATUS" = "available" ]; then
    break
  fi
  sleep 10
done

END_EPOCH=$(date -u +%s)
END_TIME=$(date -u +%Y-%m-%dT%H:%M:%SZ)
DURATION=$((END_EPOCH - START_EPOCH))

echo "[END] Recovered at $END_TIME"
echo "[RESULT] Actual Recovery Time (RTO): ${DURATION}s ($((DURATION / 60))m $((DURATION % 60))s)"

echo "[EVENTS] Recent RDS events for $DB_ID:"
aws rds describe-events \
  --region "$REGION" \
  --source-identifier "$DB_ID" \
  --source-type db-instance \
  --duration 30 \
  --query 'Events[].{Time:Date,Message:Message}' \
  --output table
