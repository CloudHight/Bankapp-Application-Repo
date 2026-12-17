# Team 11 – Digital Banking Application
## Project Overview

### 1. What We Built

Team 11 developed BankApp, a Spring Boot REST banking application that supports customer management, bank account management and financial transaction processing.

The application uses Java 17, Spring Boot, Maven and MySQL 8.4 for the intended production database. It is packaged as a Docker image and supported by an automated DevOps delivery pipeline.

### 2. Architecture

The solution is designed around an AWS-based, multi-tier architecture.

- **Application:** Spring Boot REST API, containerized with Docker and served on port 8080.
- **Infrastructure:** AWS VPC, public and private subnets, Internet Gateway, NAT Gateway, bastion host and application infrastructure, provisioned using Terraform.
- **Database:** Amazon RDS MySQL 8.4, configured for private access, encryption, automated backups and Multi-AZ availability.
- **CI/CD:** Jenkins automates builds, tests, security checks, artifact publishing and deployment.
- **Code quality:** SonarQube provides code analysis and quality gates.
- **Artifact management:** Nexus stores application JAR files and Docker images.
- **Deployment:** Ansible and AWS Systems Manager support automated deployment.
- **Monitoring:** Spring Boot Actuator and Amazon CloudWatch support application health and metrics monitoring.

### 3. Delivery Pipeline

The configured delivery workflow is:

```text
GitHub
   ↓
Jenkins
   ↓
Maven Build and Tests
   ↓
SonarQube Quality Gate
   ↓
OWASP Dependency Check
   ↓
Docker Build
   ↓
Trivy Image Scan
   ↓
Nexus Artifact and Image Publishing
   ↓
Staging Deployment
   ↓
Health Checks and Smoke Tests
   ↓
OWASP ZAP Baseline Scan
   ↓
Production Deployment
   ↓
Verification and Rollback Handling
```

### 4. Project Links

| Resource | Link |
|---|---|
| GitHub repository | https://github.com/CloudHight/Bankapp-Application-Repo |
| Editable architecture diagram | [Open Draw.io diagram](https://github.com/CloudHight/Bankapp-Application-Repo/blob/docs/DBA-2-infrastructure/docs/bankapp-architecture.drawio) |
| Architecture image | [View architecture PNG](https://github.com/CloudHight/Bankapp-Application-Repo/blob/docs/DBA-2-infrastructure/docs/bankapp-architecture.png) |
| Infrastructure documentation | [INFRASTRUCTURE.md](https://github.com/CloudHight/Bankapp-Application-Repo/blob/docs/DBA-2-infrastructure/docs/INFRASTRUCTURE.md) |
| Operations guide | [OPERATIONS.md](https://github.com/CloudHight/Bankapp-Application-Repo/blob/docs/DBA-2-infrastructure/docs/OPERATIONS.md) |
| Observability runbook | [OBSERVABILITY.md](https://github.com/CloudHight/Bankapp-Application-Repo/blob/docs/DBA-2-infrastructure/docs/OBSERVABILITY.md) |

**Intended application URL:** https://app.bankapp-team11.everythingops.io

### 5. Project Status

The application source code, Terraform infrastructure definitions, architecture diagrams, Jenkins pipeline and supporting technical documentation are available in the project repository.

The DNS/SSL documentation records an issued wildcard ACM certificate and verified DNS delegation. Final application DNS integration, live deployment and public application availability remain subject to confirmation.

**Project outcome:** Team 11 established a containerized digital banking application and an AWS-based DevOps delivery architecture designed to support automated builds, security scanning, deployment, database availability and operational monitoring.