# BankApp Operations and Deployment Guide

## 1. Purpose

This guide describes the BankApp application, infrastructure, CI/CD pipeline, deployment process, database operations, security, monitoring and troubleshooting procedures.

It is intended to help engineers understand the system, support deployments and identify outstanding operational requirements.

**Deployment status note:** Terraform and Jenkins configuration describe the intended infrastructure and automation. A configuration file alone does not prove that a resource is currently deployed or operational. Deployment-dependent activities that have not been confirmed are identified as pending verification.

## 2. Application Overview

BankApp is a Spring Boot REST banking application supporting customer, account and transaction operations.

Key application details:

| Item | Configuration |
|---|---|
| Application framework | Spring Boot |
| Programming language | Java 17 |
| Build tool | Maven |
| Container runtime | Eclipse Temurin Java 17 JRE |
| Container port | 8080 |
| API base path | `/api/v1` |
| Health endpoint | `/actuator/health` |
| Production database | MySQL 8.4 |
| Local/test database | H2, as configured |
| Production database migrations | Flyway |

The architecture diagram is available in:

- `docs/bankapp-architecture.drawio` — editable diagram.
- `docs/bankapp-architecture.png` — diagram image.

## 3. Building and Running the Application

Run commands from the repository root.

### Build and test

```bash
mvn clean verify
```

### Package without running tests

```bash
mvn -DskipTests package
```

### Run locally

```bash
mvn spring-boot:run
```

### Run with Docker Compose

Where the Docker Compose configuration is available:

```bash
docker compose up --build
```

Docker Compose is intended for local development and testing. It is not the AWS production deployment procedure.

The Docker image uses Java 17 JRE and exposes port 8080.

## 4. CI/CD Pipeline

The Jenkins pipeline automates the build, security checks, artifact publishing and deployment workflow.

The configured pipeline stages include:

1. Source code checkout.
2. Maven build and automated tests.
3. SonarQube code quality analysis.
4. SonarQube quality gate.
5. OWASP Dependency-Check.
6. Docker image build.
7. Trivy container image scanning.
8. Publication of the application JAR to Nexus.
9. Publication of the Docker image to the Nexus registry.
10. Deployment to staging.
11. Application health verification and staging smoke testing.
12. OWASP ZAP baseline security testing after staging deployment.
13. Production deployment and deployment verification.
14. Rollback handling when deployment verification fails.

### Security gates

The configured security controls include:

- OWASP Dependency-Check fails the pipeline for vulnerabilities meeting the configured CVSS threshold of 7 or higher.
- Trivy is configured to fail the image scan for HIGH and CRITICAL vulnerabilities.
- SonarQube quality-gate results are used to control pipeline progression.
- OWASP ZAP baseline testing is included after staging deployment.

See `docs/JIRA-SECURITY-GATES.md` and `security/EXCEPTIONS.md` for related security documentation.

### Jenkins credentials and configuration

Jenkins requires configured credentials and integrations for the services used by the pipeline, including:

- Nexus repository credentials.
- SonarQube server configuration and authentication.
- OWASP Dependency-Check NVD API key.
- AWS permissions and access required for deployment.
- Any required deployment and registry credentials.

Credential values, passwords, API keys and private keys must be stored in Jenkins credentials or approved AWS secret-management services. They must never be committed to Git.

## 5. Docker and Nexus

The pipeline builds the BankApp Docker image after the Maven build.

The resulting image is scanned with Trivy before publication to the Nexus Docker registry.

The application JAR and Docker image are published to Nexus for controlled artifact storage and deployment.

The deployment process uses an immutable Docker image digest:

```text
registry/bankapp@sha256:<image-digest>
```

Using an image digest makes it possible to identify the exact image deployed and supports release traceability and rollback.

Nexus availability, image publication and registry access should be confirmed in the relevant Jenkins build and Nexus environment.

## 6. AWS Infrastructure

The Terraform configuration is organized into separate infrastructure components.

| Component | Purpose |
|---|---|
| Bootstrap | Establishes Terraform remote state storage |
| Network | Creates the VPC, subnets, gateways and network security |
| Bastion | Provides controlled administrative access |
| Jenkins | Hosts CI/CD automation |
| SonarQube | Provides code quality analysis |
| Nexus | Stores build artifacts and Docker images |
| Ansible | Provides deployment automation |
| Docker host | Provides the configured application-host infrastructure |
| Production RDS | Provides the production MySQL database |
| Staging RDS | Provides the staging database |
| DNS and SSL | Manages Route 53 delegation and ACM certificate resources |
| Autoscaling | Defines the application load balancer and Auto Scaling Group |

The infrastructure is configured for AWS Region `eu-west-3` (Paris).

### Network configuration

The network Terraform configuration defines:

- VPC CIDR: `10.11.0.0/16`.
- Public subnets: `10.11.1.0/24` and `10.11.2.0/24`.
- Private subnets: `10.11.11.0/24` and `10.11.12.0/24`.
- Internet Gateway for public subnet connectivity.
- NAT Gateway for outbound connectivity from private subnets.
- Security groups controlling access between infrastructure components.

Private infrastructure should be accessed through approved administrative paths, such as the bastion host or AWS Systems Manager, according to the relevant access configuration.

### Terraform state

Terraform remote state is stored in an encrypted S3 backend with state locking enabled through `use_lockfile`.

The state files are separated by infrastructure component. Engineers should use the backend configuration in each Terraform module rather than creating independent state files.

Never commit Terraform state files, AWS credentials or secret variable files to the repository.

### Provisioning sequence

The documented infrastructure provisioning sequence is:

1. Bootstrap.
2. Network.
3. Bastion.
4. Jenkins, SonarQube and Nexus.
5. Database infrastructure.
6. DNS and SSL.
7. Autoscaling and application infrastructure.

Before provisioning, review the module variables and dependencies. Run Terraform formatting, initialization, validation and plan commands. Review the plan before applying changes.

Example:

```bash
terraform fmt -check
terraform init
terraform validate
terraform plan
```

Apply only after the plan has been reviewed and approved.

## 7. AWS Deployment Procedure

The Jenkins pipeline uses AWS Systems Manager Run Command to initiate deployment operations on the Ansible server.

The configured process is:

1. Identify the appropriate staging or production environment.
2. Obtain the relevant RDS endpoint.
3. Resolve the environment-specific database secret references.
4. Locate the Ansible server.
5. Retrieve the deployment playbook from the configured S3 location.
6. Execute the Ansible playbook using the appropriate environment inventory.
7. Deploy the Docker image using its immutable digest.
8. Check application readiness.
9. Perform the configured smoke test where applicable.
10. Record the deployment result.

The deployment playbook is expected at:

```text
ansible-script/deploy-bankapp.yml
```

It is retrieved from the configured S3 deployment scripts bucket at deployment time. It is not present in the checked-out repository, so its availability and compatibility are deployment prerequisites.

### Deployment verification

The pipeline checks the application readiness endpoint:

```text
/actuator/health/readiness
```

The configured health-check process retries at intervals of approximately ten seconds, up to the configured maximum of 30 attempts.

Staging smoke testing is performed when the smoke-test script is available. If the script is absent, the pipeline is configured to skip that test. Production verification uses the readiness check rather than the staging smoke-test procedure.

### Deployment records

The pipeline records information such as:

- Deployment environment.
- Release identifier.
- Git commit.
- Docker image digest.
- SSM command identifier.
- Ansible instance identifier.
- Deployment status.
- Timestamp and Jenkins build reference.

These records are archived as Jenkins build artifacts.

### Rollback

The pipeline uses AWS Systems Manager Parameter Store to retrieve the previous successful release reference from an environment-specific last-good parameter.

If deployment verification fails, the pipeline attempts to redeploy the previous image digest and verify the application again.

Possible rollback outcomes include:

- Successful restoration of the previous release.
- No previous release available.
- Rollback failure.

If no previous release exists or rollback fails, manual recovery is required.

A failed deployment should be investigated using the Jenkins logs, SSM command output, Ansible output and deployment records.

## 8. Database Operations

The production database Terraform configuration specifies:

| Setting | Configuration |
|---|---|
| Database engine | MySQL 8.4 |
| Instance class | db.t3.medium |
| Initial storage | 20 GiB |
| Maximum autoscaled storage | 100 GiB |
| Deployment | Multi-AZ |
| Encryption | Enabled |
| Public accessibility | Disabled |
| Backup retention | 7 days |
| Backup window | 02:00–03:00 UTC |
| Database port | 3306 |

The database is placed in private subnets. Security-group rules restrict database access to the configured application security group, with optional bastion access controlled by a Terraform variable.

Database credentials are stored in AWS Secrets Manager rather than hardcoded into the application or repository.

The production parameter group requires secure database transport.

### Staging database

A separate staging RDS Terraform module is present in the repository. Its deployment and operational status must be confirmed in AWS before it is treated as an available environment.

### Backup and restoration

Production RDS automated backups are configured with a seven-day retention period.

Operational recovery should include:

1. Confirming that automated backups and recovery points are available.
2. Identifying the required recovery point.
3. Restoring to a separate database instance where appropriate.
4. Checking database availability and application connectivity.
5. Validating the restored application data.
6. Recording the recovery result and recovery time.

A configured backup retention period is not proof that restoration has been successfully tested. A restoration exercise must be performed and documented before recovery readiness is declared.

### Multi-AZ and failover

The production database configuration specifies Multi-AZ deployment.

Multi-AZ supports database availability through a standby deployment. Actual failover behaviour and application recovery must be tested in the deployed environment.

Do not describe failover as successfully tested without recorded test evidence.

## 9. DNS and SSL/TLS

The project domain is:

```text
bankapp-team11.everythingops.io
```

The DNS/SSL Terraform module defines:

- A Route 53 hosted zone.
- DNS delegation through NS records.
- An ACM wildcard certificate.
- DNS validation records.
- Conditional BankApp and SonarQube load-balancer alias records.

The wildcard certificate is:

```text
*.bankapp-team11.everythingops.io
```

The DNS/SSL documentation records the certificate status as `ISSUED` on 11 December 2026 and confirms that DNS delegation was verified.

The certificate being issued does not automatically make the application accessible over HTTPS.

### Outstanding DNS integration

The BankApp and SonarQube Route 53 alias records depend on their respective load-balancer details being supplied to the DNS/SSL Terraform module.

The variables default to `null`, so the aliases are not created unless the relevant load-balancer DNS name and canonical hosted-zone ID are provided.

The autoscaling configuration defines an HTTPS listener and HTTP-to-HTTPS redirection for the BankApp load balancer.

The SonarQube load-balancer configuration inspected defines an HTTP listener. Its HTTPS configuration remains an outstanding integration item.

Before declaring public HTTPS access operational, confirm:

- The relevant load balancer exists.
- The certificate is attached to its HTTPS listener.
- DNS aliases point to the correct load balancer.
- HTTP redirects to HTTPS where required.
- DNS resolution and HTTPS connectivity succeed.

Keep ACM DNS validation records in place to support certificate renewal.

## 10. High Availability and Autoscaling

The application autoscaling Terraform configuration defines:

- An Application Load Balancer across two public subnets.
- An HTTPS listener using the ACM certificate from DNS/SSL remote state.
- HTTP-to-HTTPS redirection.
- A target group forwarding application traffic to port 8080.
- An Auto Scaling Group using private subnets.
- Minimum capacity of one instance.
- Desired capacity of one instance.
- Maximum capacity of three instances.
- ELB health checks.
- CPU target tracking at an average of 50%.

The configured health-check path in the autoscaling target group is:

```text
/actuator/health
```

The Jenkins deployment verification uses:

```text
/actuator/health/readiness
```

These are different checks and should be kept consistent with the intended application health policy.

The Auto Scaling Group configuration allows additional application instances to be launched as required. However, a desired capacity of one means that multiple running instances are not guaranteed.

High availability and scaling behaviour must be confirmed through AWS resource status and controlled testing.

## 11. Monitoring and Observability

The application uses Spring Boot Actuator and Micrometer metrics.

The application configuration defines health, liveness and readiness endpoints, with database connectivity included in readiness checks.

### Health endpoints

| Endpoint | Purpose |
|---|---|
| `/actuator/health` | Overall application health |
| `/actuator/health/liveness` | Indicates whether the application process is alive |
| `/actuator/health/readiness` | Indicates whether the application is ready to serve requests |
| `/actuator/metrics` | Application metrics |
| `/actuator/prometheus` | Prometheus-format metrics |
| `/actuator/info` | Application information |

Health details are restricted according to the active profile. Production health details are configured not to expose component information.

Monitoring credentials are supplied through environment variables. Production requires `ACTUATOR_USERNAME` and `ACTUATOR_PASSWORD`; local fallback credentials must not be used in production.

### CloudWatch metrics

The production profile enables CloudWatch metrics export using the namespace:

```text
BankApp/Application
```

The configured export interval defaults to one minute.

Metrics include:

- HTTP request counts and error outcomes.
- Request latency and percentiles.
- JVM memory and thread usage.
- Process and system CPU.
- HikariCP database connection-pool metrics.

The application uses its AWS instance role for CloudWatch publishing rather than storing AWS access keys in the container.

### RDS CloudWatch alarms

The production RDS Terraform configuration defines alarms for:

| Metric | Default threshold |
|---|---|
| CPU utilization | 80% |
| Free storage | Below 2 GiB |
| Freeable memory | Below 512 MiB |
| Database connections | 100 |
| Write latency | 20 milliseconds |

The alarms are configured to publish notifications through an SNS topic. Email subscription and successful notification delivery must be confirmed in AWS.

### Observability test evidence

The observability runbook records local verification performed on 14 December 2026.

The recorded results include:

- Health, liveness and readiness endpoints returned HTTP 200 and `UP`.
- Actuator metrics authentication returned HTTP 401 without credentials and HTTP 200 with valid monitoring credentials.
- Request metrics included successful requests and controlled HTTP 500 and 503 responses.
- CloudWatch received application request, JVM, CPU and connection-pool metrics during the recorded test.
- The controlled-failure test recorded an increase in request errors.

The runbook recorded approximately 41 requests per minute during the sampled failure window, 16 server errors per minute and an observed p95 latency of up to approximately 184.55 ms.

These results demonstrate the recorded observability test. They should not be presented as proof that the production AWS application dashboard is currently deployed and operational.

See `docs/OBSERVABILITY.md` for the detailed test procedure, metrics, security settings and troubleshooting guidance.

## 12. Troubleshooting

| Problem | Initial checks |
|---|---|
| Jenkins build failure | Review Maven output, test results and Jenkins console logs. |
| SonarQube quality-gate failure | Review analysis results and quality-gate conditions. |
| Dependency scan failure | Review OWASP Dependency-Check findings and CVSS scores. |
| Trivy scan failure | Review HIGH and CRITICAL image findings. |
| Nexus publication failure | Check Nexus availability, repository configuration and Jenkins credentials. |
| Deployment failure | Review Jenkins logs, SSM command status and Ansible output. |
| Application not ready | Check application logs, readiness endpoint and database connectivity. |
| Database connection failure | Check RDS status, endpoint, security groups and Secrets Manager references. |
| DNS failure | Check Route 53 delegation, alias records and target load balancer. |
| HTTPS failure | Check ACM certificate status, listener configuration and DNS resolution. |
| Missing CloudWatch metrics | Check the production profile, namespace, environment dimensions and IAM permissions. |
| Missing RDS alerts | Check CloudWatch alarm state, SNS topic and subscription confirmation. |

For a database outage, distinguish between liveness and readiness. A database connectivity problem should make the application unready; it should not automatically be treated as a reason to restart a healthy application process.

## 13. Known Limitations and Outstanding Work

The following items require deployment or operational confirmation:

1. Confirm that all Terraform infrastructure components have been applied successfully.
2. Confirm Jenkins, SonarQube, Nexus, Ansible and Docker host availability.
3. Confirm that the external S3 deployment playbook exists and executes successfully.
4. Confirm staging and production database availability.
5. Perform and record an RDS backup restoration exercise.
6. Perform and record a Multi-AZ failover exercise.
7. Supply the actual BankApp and SonarQube ALB details to the DNS/SSL module and create the required aliases.
8. Confirm BankApp HTTPS listener and DNS connectivity.
9. Configure and verify SonarQube HTTPS where required.
10. Confirm application Auto Scaling Group health, capacity and scaling behaviour.
11. Confirm CloudWatch dashboard deployment and live production metric ingestion.
12. Confirm SNS subscription and alert delivery.
13. Review and reconcile the application health-check paths used by Jenkins and the ALB.
14. Collect deployment, security-scan, monitoring and recovery evidence for final operational handover.

Resources not yet deployed must be identified as pending deployment. Configured but untested capabilities must be identified as awaiting verification.

## 14. Operational Handover Checklist

Before declaring the environment fully operational, the responsible team should collect:

- [ ] Terraform apply results and resource outputs.
- [ ] AWS resource status for all required infrastructure.
- [ ] Successful Jenkins build and deployment records.
- [ ] SonarQube quality-gate results.
- [ ] OWASP Dependency-Check and Trivy scan results.
- [ ] Nexus JAR and Docker image publication evidence.
- [ ] Staging and production application health-check results.
- [ ] Smoke-test results where applicable.
- [ ] Database connectivity and backup evidence.
- [ ] Backup restoration and failover test results.
- [ ] DNS resolution and HTTPS connectivity evidence.
- [ ] Auto Scaling Group and load-balancer health evidence.
- [ ] CloudWatch metrics, dashboard and alarm evidence.
- [ ] Confirmed SNS notification delivery.
- [ ] Deployment and rollback evidence.

## 15. Related Documentation

- `README.md` — application overview and development instructions.
- `docs/INFRASTRUCTURE.md` — infrastructure architecture and Terraform information.
- `docs/OBSERVABILITY.md` — monitoring, health checks, metrics and test evidence.
- `docs/JIRA-SECURITY-GATES.md` — security gate documentation.
- `docs/bankapp-architecture.drawio` — editable architecture diagram.
- `docs/bankapp-architecture.png` — architecture diagram image.
- `security/EXCEPTIONS.md` — security exceptions.
- `terraform/` — infrastructure provisioning modules.
- `Jenkinsfile` — CI/CD and deployment pipeline configuration.

---

**Document status:** Prepared for project documentation handover. Infrastructure deployment, production operation and outstanding tests must be confirmed by the responsible infrastructure and operations teams.