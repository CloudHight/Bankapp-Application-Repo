#!/usr/bin/env bash
# Collect Build-wise URLs and artifact links for Jira evidence.
# Run this on a machine with access to the Jenkins UI (for example, through the SSM tunnel).
set -euo pipefail

JENKINS_URL="${JENKINS_URL:-http://127.0.0.1:8080}"
JOB_NAME="${JOB_NAME:-BankApp-Security-Gates}"
if [ $# -gt 0 ]; then BUILDS=("$@"); else BUILDS=(1 2 3 4 6 7 8); fi

for build in "${BUILDS[@]}"; do
  base="${JENKINS_URL%/}/job/${JOB_NAME}/${build}"
  cat <<EOF
Build #${build}
  URL: ${base}/
  Console: ${base}/console
  Artifacts: ${base}/artifact/
  Trivy report: ${base}/artifact/security-reports/trivy-report.json
  Dependency-Check HTML: ${base}/artifact/security/gate-demo/target/dependency-check-report.html
  Dependency-Check JSON: ${base}/artifact/security/gate-demo/target/dependency-check-report.json
  Release marker: ${base}/artifact/security-reports/release-eligibility.txt
EOF
done
