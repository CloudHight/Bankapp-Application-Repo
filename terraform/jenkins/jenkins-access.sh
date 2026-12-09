#!/usr/bin/env bash
# Open the private Jenkins UI through an IAM-authenticated SSM tunnel.
set -euo pipefail

export AWS_PROFILE="${AWS_PROFILE:-team11}"
export AWS_REGION="${AWS_REGION:-eu-west-3}"

# Prefer the user-local Session Manager plugin when it is present.
SCRIPT_DIR="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
LOCAL_TOOL_BIN="$SCRIPT_DIR/../../.tools/bin"
if [[ -x "$LOCAL_TOOL_BIN/session-manager-plugin" ]]; then
  export PATH="$LOCAL_TOOL_BIN:$PATH"
fi

INSTANCE_ID="${1:-${JENKINS_INSTANCE_ID:-}}"
if [[ -z "$INSTANCE_ID" ]]; then
  echo "Usage: $0 <instance-id>" >&2
  echo "Or set JENKINS_INSTANCE_ID from the Terraform output." >&2
  exit 2
fi

exec aws ssm start-session \
  --target "$INSTANCE_ID" \
  --region "$AWS_REGION" \
  --document-name AWS-StartPortForwardingSession \
  --parameters '{"portNumber":["8080"],"localPortNumber":["8080"]}'
