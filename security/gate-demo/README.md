# Security gate verification fixtures

These files exist to prove that the release security gates **block** a build when a
HIGH or CRITICAL vulnerability has no approved exception, and that they **pass** when
a time-limited exception is active. They are test fixtures, not part of BankApp.

## What is vulnerable

Both fixtures use Log4j Core 2.14.1, which has known HIGH/CRITICAL CVEs:

| CVE | Severity |
|---|---|
| CVE-2021-44228 | CRITICAL |
| CVE-2021-45046 | CRITICAL |
| CVE-2021-45105 | HIGH |

The NVD can add more CVEs to this old version over time, so the Dependency-Check
exception is package-scoped to both `log4j-core` and `log4j-api` (the latter is a
transitive dependency). BankApp release exceptions remain CVE-specific.

- `pom.xml` declares `org.apache.logging.log4j:log4j-core:2.14.1` for Dependency-Check.
- `trivy/Dockerfile` builds a `scratch` image containing only that JAR. The JAR is
  downloaded into `security/gate-demo/trivy/` at build time; it is gitignored.

The BankApp `pom.xml` does not reference this module, and the application Dockerfile
does not use the demo image.

## Exception records

These are demonstration records, **not approved exceptions for BankApp releases**.

| ID | Scanner | Justification | Owner | Expiry | Purpose |
|---|---|---|---|---|---|
| DEMO-EX-001 | Dependency-Check | Deliberately vulnerable test fixture; proves the gate can be opened by a time-limited exception | delightsome | 2027-12-31 | `suppressions-exception-active.xml` |
| DEMO-EX-001 (expired) | Dependency-Check | Same exception after expiry; proves the gate closes again | delightsome | 2020-01-01 | `suppressions-exception-expired.xml` |
| DEMO-EX-001 | Trivy | Deliberately vulnerable test fixture; proves the gate can be opened by a time-limited exception | delightsome | 2027-12-31 | `trivy/active.trivyignore` |
| DEMO-EX-001 (expired) | Trivy | Same exception after expiry; proves the gate closes again | delightsome | 2020-01-01 | `trivy/expired.trivyignore` |

Real release exceptions belong in `security/EXCEPTIONS.md` with an approver, not here.

## Jenkins job setup

Create a Pipeline-from-SCM job named `BankApp-Security-Gates`:

- Repository: `https://github.com/CloudHight/Bankapp-Application-Repo.git`
- Branch: `security_gates` (or the branch containing the merged change)
- Script path: `ci/Jenkinsfile.security-gates`

Run it with these parameter combinations:

| SCANNER | SCENARIO | Expected build | Evidence |
|---|---|---|---|
| trivy | vulnerable | FAILURE | `trivy-report.json`; no release marker |
| trivy | exception-active | SUCCESS | `trivy-report.json`; release marker exists |
| trivy | exception-expired | FAILURE | `trivy-report.json`; no release marker |
| dependency-check | vulnerable | FAILURE | HTML/XML/JSON report; no release marker |
| dependency-check | exception-active | SUCCESS | HTML/XML/JSON report; release marker exists |
| dependency-check | exception-expired | FAILURE | HTML/XML/JSON report; no release marker |

`Release eligibility marker` is the demonstration's stand-in for the publish/release
stages. It runs only if the selected gate passes, so a failed gate build proves the
release path was not reached.

## Running locally

Dependency-Check requires network access to the NVD and can take a while on the first run:

```bash
mvn -f security/gate-demo/pom.xml \
  -Ddemo.suppressions=suppressions-vulnerable.xml \
  dependency-check:check
```

Trivy requires a Docker daemon:

```bash
curl -fsSL \
  https://repo.maven.apache.org/maven2/org/apache/logging/log4j/log4j-core/2.14.1/log4j-core-2.14.1.jar \
  -o security/gate-demo/trivy/log4j-core-2.14.1.jar

docker build -t bankapp-security-gate-demo:verify security/gate-demo/trivy

trivy image --scanners vuln \
  --ignorefile security/gate-demo/trivy/empty.trivyignore \
  --severity HIGH,CRITICAL --exit-code 1 \
  bankapp-security-gate-demo:verify
```

For a passing exception run, replace `empty.trivyignore` with `active.trivyignore`.
For an expired exception run, use `expired.trivyignore`.
