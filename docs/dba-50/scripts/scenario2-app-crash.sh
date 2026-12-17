#!/usr/bin/env bash
set -euo pipefail

REGION="eu-west-3"
INSTANCE_ID="i-0b1e5ee883d80136a"
INSTANCE_NAME="team11-docker-server"
LOG_FILE="$HOME/dba50-evidence/logs/scenario2-app-crash.log"

mkdir -p "$(dirname "$LOG_FILE")"
exec > >(tee -a "$LOG_FILE") 2>&1

echo "========================================"
echo "DBA-50 Scenario 2: Application Host Crash (Controlled Reboot)"
echo "Instance: $INSTANCE_NAME ($INSTANCE_ID) | Region: $REGION"
echo "========================================"

echo "[PRE-CHECK] Current state:"
aws ec2 describe-instance-status \
  --region "$REGION" \
  --instance-ids "$INSTANCE_ID" \
  --include-all-instances \
  --query 'InstanceStatuses[0].{State:InstanceState.Name,SystemStatus:SystemStatus.Status,InstanceStatus:InstanceStatus.Status}' \
  --output table

START_EPOCH=$(date -u +%s)
START_TIME=$(date -u +%Y-%m-%dT%H:%M:%SZ)
echo "[START] Triggering controlled reboot at $START_TIME"

aws ec2 reboot-instances \
  --region "$REGION" \
  --instance-ids "$INSTANCE_ID"

echo "[POLL] Waiting for $INSTANCE_ID to return to running + ok/ok..."
sleep 15
while true; do
  RESULT=$(aws ec2 describe-instance-status \
    --region "$REGION" \
    --instance-ids "$INSTANCE_ID" \
    --include-all-instances \
    --query 'InstanceStatuses[0].[InstanceState.Name,SystemStatus.Status,InstanceStatus.Status]' \
    --output text)
  read -r STATE SYS_STATUS INST_STATUS <<< "$RESULT"
  echo "  $(date -u +%H:%M:%SZ) | state=$STATE | system=$SYS_STATUS | instance=$INST_STATUS"
  if [ "$STATE" = "running" ] && [ "$SYS_STATUS" = "ok" ] && [ "$INST_STATUS" = "ok" ]; then
    break
  fi
  sleep 10
done

END_EPOCH=$(date -u +%s)
END_TIME=$(date -u +%Y-%m-%dT%H:%M:%SZ)
DURATION=$((END_EPOCH - START_EPOCH))

echo "[END] Recovered at $END_TIME"
echo "[RESULT] Actual Recovery Time (RTO): ${DURATION}s ($((DURATION / 60))m $((DURATION % 60))s)"
