#!/usr/bin/env bash
set -euo pipefail

REGION="eu-west-3"
SG_ID="sg-02014fa55ee7ff5b7"
SG_NAME="team11-sonarqube-sg"
SRC_SG="sg-0b23f91d619a83161"
PROTO="tcp"
PORT="9000"
LOG_FILE="$HOME/dba50-evidence/logs/scenario3-sg-block.log"

mkdir -p "$(dirname "$LOG_FILE")"
exec > >(tee -a "$LOG_FILE") 2>&1

echo "========================================"
echo "DBA-50 Scenario 3: Network / Security Group Block"
echo "SG: $SG_NAME ($SG_ID) | Blocked Source SG: $SRC_SG ($PROTO/$PORT)"
echo "========================================"

echo "[PRE-CHECK] Current ingress rules:"
aws ec2 describe-security-groups \
  --region "$REGION" \
  --group-ids "$SG_ID" \
  --query 'SecurityGroups[0].IpPermissions' \
  --output json

RESTORED=0
restore_rule() {
  if [ "$RESTORED" -eq 0 ]; then
    echo "[RECOVERY] Restoring ingress rule ($PROTO port $PORT from source SG $SRC_SG)..."
    aws ec2 authorize-security-group-ingress \
      --region "$REGION" \
      --group-id "$SG_ID" \
      --ip-permissions "IpProtocol=$PROTO,FromPort=$PORT,ToPort=$PORT,UserIdGroupPairs=[{GroupId=$SRC_SG,Description='SonarQube UI and health check from ALB'}]" > /dev/null
    RESTORED=1

    END_EPOCH=$(date -u +%s)
    END_TIME=$(date -u +%Y-%m-%dT%H:%M:%SZ)
    DURATION=$((END_EPOCH - START_EPOCH))
    echo "[END] Restored at $END_TIME"
    echo "[RESULT] Actual Recovery Time (RTO): ${DURATION}s (${DURATION}s)"

    echo "[POST-CHECK] Restored ingress rules:"
    aws ec2 describe-security-groups \
      --region "$REGION" \
      --group-ids "$SG_ID" \
      --query 'SecurityGroups[0].IpPermissions' \
      --output json
  fi
}
trap restore_rule EXIT

START_EPOCH=$(date -u +%s)
START_TIME=$(date -u +%Y-%m-%dT%H:%M:%SZ)
echo "[START] Revoking ingress ($PROTO port $PORT from source SG $SRC_SG) at $START_TIME"

aws ec2 revoke-security-group-ingress \
  --region "$REGION" \
  --group-id "$SG_ID" \
  --ip-permissions "IpProtocol=$PROTO,FromPort=$PORT,ToPort=$PORT,UserIdGroupPairs=[{GroupId=$SRC_SG}]" > /dev/null

echo "[BLOCKED] Rule removed. Verifying absence in SG..."
aws ec2 describe-security-groups \
  --region "$REGION" \
  --group-ids "$SG_ID" \
  --query 'SecurityGroups[0].IpPermissions' \
  --output json

sleep 5
restore_rule
