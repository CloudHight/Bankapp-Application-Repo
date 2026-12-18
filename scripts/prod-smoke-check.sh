#!/bin/bash
# DBA-46: read-only post-deployment checks for production.
# Never creates or changes data, so it is safe to run on prod.
set -u
URL="${1:-https://app.bankapp-team11.everythingops.io}"
FAIL=0
 
check() { # name, path, expected HTTP code
  code=$(curl -s -o /dev/null -w "%{http_code}" "$URL$2")
  if [ "$code" = "$3" ]; then echo "PASS: $1 ($code)"; else echo "FAIL: $1 (got $code, expected $3)"; FAIL=1; fi
}
 
check "Health is UP"        /actuator/health          200
check "Metrics need login"  /actuator/metrics         401
check "Swagger disabled"    /swagger-ui/index.html    404
exit $FAIL
