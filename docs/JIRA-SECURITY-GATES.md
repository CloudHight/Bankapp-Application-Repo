# Jira description: Security gate enforcement

## User story

As a DevSecOps engineer, I want Jenkins to enforce defined vulnerability thresholds so
that unsafe builds cannot be released.

## Summary

- Enforced HIGH/CRITICAL release gates for Trivy and CVSS >= 7.0 for OWASP
  Dependency-Check. Both gates run before Nexus publication.
- Added archived vulnerability reports and a release-eligibility summary that is only
  created when the gates pass.
- Added a separate Jenkins verification job with deliberately vulnerable fixtures to
  demonstrate blocking, active exceptions, and expired exceptions.
- Patched the BankApp runtime image so it passes the Trivy gate.
- Recorded approved exceptions with owner, justification, and expiry.

## Acceptance evidence

Job: `BankApp-Security-Gates`

| Build | Scanner | Scenario | Result | Evidence |
|---|---|---|---|---|
| #1 | Trivy | vulnerable | FAILURE | report archived; no release marker |
| #2 | Trivy | exception-active | SUCCESS | report and release marker archived |
| #3 | Trivy | exception-expired | FAILURE | report archived; no release marker |
| #4 | Dependency-Check | vulnerable | FAILURE | HTML/XML/JSON report; no release marker |
| #6 | Dependency-Check | exception-active | SUCCESS | HTML/XML/JSON report; release marker archived |
| #7 | Dependency-Check | exception-expired | FAILURE | HTML/XML/JSON report; no release marker |

Build #5 was an earlier attempt using an outdated fixture and is superseded by #6.

## Scope of verification

- Gate blocking, report archiving, and release-marker behavior were executed in Jenkins
  for all six builds above.
- Trivy active/expired `exp:` behavior was also confirmed directly with the CLI:
  active exception exit 0; expired exception exit 1.
- Dependency-Check active/expired `until` behavior was confirmed against the deliberately
  vulnerable demo module: active `DC_EXIT:0`; expired `DC_EXIT:1`.
- BankApp's own Dependency-Check exception verification showed `DC_EXIT:0` after EX-002.
- BankApp image scanning failed before the base-image patch on CVE-2026-136270
  (libc6/libc-bin/locales) and passed with 0 HIGH/CRITICAL findings after `apt-get upgrade`.

## Current release-pipeline prerequisites

A full green release-pipeline run still requires Team11 Nexus and SonarQube endpoints,
credentials, the NVD API key, and the new deployment controller configuration. The
security-gate verification job does not require those services.

## Links

- Branch: `security_gates`
- Verification job: `BankApp-Security-Gates`
- Exception register: `security/EXCEPTIONS.md`
- Demo fixtures: `security/gate-demo/`
