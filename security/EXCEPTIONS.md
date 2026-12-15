# Security gate exceptions

The Jenkins pipeline stops a release when Dependency-Check or Trivy finds a High or Critical vulnerability. An exception lets a build continue for a limited time when a finding can't be fixed straight away.

Fixing the vulnerability is always the first choice. Exceptions are also used for false positives, where a scanner has flagged something that doesn't apply to this app.

## Rules

- Every exception needs a justification, an owner, an approver and an expiry date.
- The owner and the approver must be different people.
- The longest allowed period is **14 days for Critical** and **30 days for High**.
- Exceptions can't be renewed automatically. To extend one, submit a new request with an updated justification.

**Approver:** team lead. *(Proposed. The team still needs to confirm this and the time limits.)*

## How to request an exception

1. Create a Jira ticket with the vulnerability ID (CVE), the affected package, its severity and the reason it can't be fixed now.
2. Add a row to the register below, using the next EX number.
3. Add the entry to the file for the scanner that reported it, using the same expiry date. If both scanners report it, add it to both.
   - Dependency-Check: `security/dependency-check-suppressions.xml`
   - Trivy: `.trivyignore`
4. Open a pull request and link the Jira ticket.
5. The exception takes effect when the approver approves and merges the pull request.

## When an exception expires

The scanner stops applying the exception on the expiry date, so the next build fails if the vulnerability is still there. The owner must then fix it or submit a new request. Once it's fixed or no longer needed, remove its entry from the scanner file and set its status to Closed.

## Register

| ID | CVE | Scanner | Package or image | Severity | Justification | Owner | Approver | Approved on | Expires on | Jira | Status |
|---|---|---|---|---|---|---|---|---|---|---|---|
| EX-001 | CVE-2025-7962 | Dependency-Check | org.eclipse.angus:angus-activation 2.0.3 | High | False positive: the CVE affects Angus Mail (SMTP), not angus-activation; Dependency-Check matched it through a low-confidence CPE. The app does not send email. No fixed version exists (2.0.3 is the latest stable). | Kim | Hina | 2026-11-27 | 2026-12-26 | CT-45 | Open |
| EX-002 | CVE-2026-144292 | Dependency-Check | swagger-ui 5.36.0 / DOMPurify 3.4.17 | Critical | swagger-ui 5.36.0 is the latest webjar and still bundles DOMPurify 3.4.17; the fix is in DOMPurify 3.5.0 and has not shipped in swagger-ui yet. Exploitation requires `SAFE_FOR_TEMPLATES` plus a template-engine reparse, which Swagger UI does not use. Reassess when an upstream swagger-ui bundles DOMPurify >= 3.5.0. | delightsome | Hina | 2026-12-10 | 2026-12-24 | DBA-44 | Open |

## Gate thresholds and reports

| Scanner | Threshold that fails a release | Reports published as Jenkins artifacts |
|---|---|---|
| OWASP Dependency-Check | Any vulnerability with CVSS >= 7.0 (HIGH or CRITICAL) | `target/dependency-check-report.html`, `.xml`, `.json` |
| Trivy | Any HIGH or CRITICAL vulnerability | `trivy-report.txt`, `trivy-report.json` |
| Trivy secret scan | Any detected secret | Build fails; no release report is produced for this scan |

A successful scan is not, by itself, evidence that the release gate passed. The release
pipeline writes `security-gate-summary.json` only after both vulnerability gates pass.
If either gate fails, the build stops before the Nexus publish stages and no summary is
created. The summary records the release ID, commit, thresholds, and report locations.

ZAP is a separate DAST check and remains report-only: its findings mark the build
UNSTABLE, while Dependency-Check and Trivy are enforcing gates.

## Verification evidence

The `BankApp-Security-Gates` job runs the same thresholds against deliberately
vulnerable fixtures. It is intentionally separate from the release pipeline so it can
be demonstrated without SonarQube, Nexus, or a deployment controller.

Expected outcomes:

| Scenario | Build result | Why |
|---|---|---|
| `vulnerable` | FAILURE | HIGH/CRITICAL findings exist and no exception is applied |
| `exception-active` | SUCCESS | The demo exception is valid and unexpired |
| `exception-expired` | FAILURE | The exception date has passed, so the finding blocks again |

The job archives the scanner report in every run. A passing run also archives
`release-eligibility.txt`; a failing run does not reach that stage. The fixture
definitions, parameters, and expected results are documented in
`security/gate-demo/README.md`.

### Verified gate behavior

The following checks were run against the real tools:

| Check | Result |
|---|---|
| Trivy exits 1 on the deliberately vulnerable Log4j 2.14.1 image with no exception | PASS |
| Trivy exits 0 with the active demo exception (`exp:2027-12-31`) | PASS |
| Trivy exits 1 with the expired demo exception (`exp:2020-01-01`) | PASS |
| Dependency-Check fails BankApp with `CVE-2026-144292` (CVSS 10.0) before EX-002 | PASS |
| Dependency-Check passes BankApp with EX-001 and EX-002 applied | PASS |
| Trivy fails the old BankApp image on `CVE-2026-136270` (HIGH, libc6/libc-bin/locales) | PASS |
| Trivy passes the BankApp image after `apt-get upgrade` updates those packages | PASS |

The Dependency-Check exception check used the existing `security/dependency-check-suppressions.xml`.
The scan log shows `BUILD SUCCESS` after the HIGH finding was suppressed, while lower-severity
findings remain visible in the report but do not cross the CVSS 7.0 threshold.

## Jenkins verification builds

Job: `BankApp-Security-Gates` (Pipeline from SCM, branch `security_gates`,
script `ci/Jenkinsfile.security-gates`).

| Build | Scanner | Scenario | Result | Archived evidence |
|---|---|---|---|---|
| #1 | Trivy | vulnerable | FAILURE | `trivy-report.json`; no release marker |
| #2 | Trivy | exception-active | SUCCESS | `trivy-report.json`; `release-eligibility.txt` |
| #3 | Trivy | exception-expired | FAILURE | `trivy-report.json`; no release marker |
| #4 | Dependency-Check | vulnerable | FAILURE | HTML/XML/JSON report; no release marker |
| #6 | Dependency-Check | exception-active | SUCCESS | HTML/XML/JSON report; `release-eligibility.txt` |
| #7 | Dependency-Check | exception-expired | FAILURE | HTML/XML/JSON report; no release marker |

Build #5 is an earlier Dependency-Check active-exception attempt made before the demo
suppression was updated for newly published Log4j CVEs. It failed correctly against the
old fixture and is superseded by #6; it is not used as passing evidence.
The `BankApp-Security-Gates` job runs the same thresholds against deliberately
vulnerable fixtures. It is intentionally separate from the release pipeline so it can
be demonstrated without SonarQube, Nexus, or a deployment controller.

Expected outcomes:

| Scenario | Build result | Why |
|---|---|---|
| `vulnerable` | FAILURE | HIGH/CRITICAL findings exist and no exception is applied |
| `exception-active` | SUCCESS | The demo exception is valid and unexpired |
| `exception-expired` | FAILURE | The exception date has passed, so the finding blocks again |

The job archives the scanner report in every run. A passing run also archives
`release-eligibility.txt`; a failing run does not reach that stage. The fixture
definitions, parameters, and expected results are documented in
`security/gate-demo/README.md`.

### Verified gate behavior

The following checks were run against the real tools:

| Check | Result |
|---|---|
| Trivy exits 1 on the deliberately vulnerable Log4j 2.14.1 image with no exception | PASS |
| Trivy exits 0 with the active demo exception (`exp:2027-12-31`) | PASS |
| Trivy exits 1 with the expired demo exception (`exp:2020-01-01`) | PASS |
| Dependency-Check fails BankApp with `CVE-2026-144292` (CVSS 10.0) before EX-002 | PASS |
| Dependency-Check passes BankApp with EX-001 and EX-002 applied | PASS |
| Trivy fails the old BankApp image on `CVE-2026-136270` (HIGH, libc6/libc-bin/locales) | PASS |
| Trivy passes the BankApp image after `apt-get upgrade` updates those packages | PASS |

The Dependency-Check exception check used the existing `security/dependency-check-suppressions.xml`.
The scan log shows `BUILD SUCCESS` after the HIGH finding was suppressed, while lower-severity
findings remain visible in the report but do not cross the CVSS 7.0 threshold.
