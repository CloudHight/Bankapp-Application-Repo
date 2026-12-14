Team11 BankApp InfrastructureArchitecture
Overview
AWS region: eu-west-3 (Paris), account 275755767148, profile team11
Terraform state: S3 bucket team11-digital-banking-tfstate-275755767148-eu-west-3 (native locking)
Domain: bankapp-team11.everythingops.io
Components
Component	Folder	State key	Owner	What it does
Bootstrap	terraform/bootstrap	(local)		State bucket
Network	terraform/network	team11/network/terraform.tfstate	Eno	VPC, subnets, NAT, security groups
Bastion	terraform/bastion		Peter	Jump host
Jenkins	terraform/jenkins			CI/CD server
SonarQube	terraform/sonarqube	team11/sonarqube/terraform.tfstate	Kachi	Code quality, behind ALB
Nexus	terraform/nexus			Artifact + Docker registry
Ansible/Docker	terraform/ansible		Damian	Config management host
RDS production	terraform/rds		Kachi	MySQL 8.4, Multi-AZ
RDS staging	terraform/rds-staging	team11/staging/rds/terraform.tfstate	Kachi	MySQL 8.4, single-AZ
Deployment order
bootstrap → 2. network → 3. bastion → 4. jenkins / sonarqube / nexus → 5. rds → 6. dns-ssl → 7. autoscaling
Access
No public SSH. Use the bastion (ProxyJump) or SSM.
Secrets
Stored in AWS Secrets Manager. Never commit .pem, .tfstate, .tfvars with secrets, or .csv keys.
CI/CD security gates
See security/EXCEPTIONS.md and docs/JIRA-SECURITY-GATES.md (Delight, DBA-44)

# Team11 BankApp Infrastructure

## 1. Overview

The Team11 BankApp infrastructure is designed to host and support a banking application on Amazon Web Services (AWS).

The infrastructure uses Terraform for provisioning and management of AWS resources. It separates application workloads, administrative access, CI/CD services, databases and supporting DevOps tools across a shared Virtual Private Cloud (VPC).

**Infrastructure details**

| Item | Configuration |
|---|---|
| Cloud provider | Amazon Web Services (AWS) |
| AWS region | `eu-west-3` (Paris) |
| AWS CLI profile | `team11` |
| Infrastructure as Code | Terraform |
| Terraform state storage | Shared S3 state bucket with native locking |
| Application domain | `bankapp-team11.everythingops.io` |
| Application framework | Spring Boot |
| Application runtime | Java 17 |

The infrastructure configuration is maintained in the `terraform/` directory of this repository.

> **Documentation status:** This document describes the infrastructure defined in the repository and information supplied by the infrastructure team. Actual deployment and operational status must be verified separately.

## 2. Infrastructure Architecture

The infrastructure is organised into the following major layers:

1. Network infrastructure.
2. Administrative access.
3. CI/CD and DevOps tools.
4. Application hosting.
5. Database infrastructure.
6. DNS, SSL and traffic management.
7. Monitoring, backup and security.

### 2.1 Network Infrastructure

**Terraform directory:** `terraform/network/`

The network stack provides the shared AWS networking foundation for the BankApp environment.

The configuration defines:

- A Virtual Private Cloud (VPC).
- Two public subnets across availability zones.
- Two private subnets across availability zones.
- An Internet Gateway for public subnet connectivity.
- A NAT Gateway for outbound internet access from private subnets.
- Public and private route tables.
- Bastion and application security groups.
- VPC DNS support and DNS hostnames.

**Network CIDR configuration**

| Network | CIDR |
|---|---|
| VPC | `10.11.0.0/16` |
| Public subnet 1 | `10.11.1.0/24` |
| Public subnet 2 | `10.11.2.0/24` |
| Private subnet 1 | `10.11.11.0/24` |
| Private subnet 2 | `10.11.12.0/24` |

Public subnets route internet traffic through the Internet Gateway. Private subnets use the NAT Gateway for outbound internet connectivity without requiring public IP addresses on their instances.

The network stack exposes outputs such as VPC ID, public subnet IDs, private subnet IDs and security group IDs. Other Terraform stacks consume these outputs through Terraform remote state.

### 2.2 Bastion Host

**Terraform directory:** `terraform/bastion/`

**Owner:** Peter

The Bastion host provides a controlled administrative entry point into the private AWS network.

The Terraform configuration defines:

- An EC2 instance in a public subnet.
- A public IP address.
- An EC2 key pair for SSH access.
- The shared Bastion security group.
- A server name identifying the Bastion instance.

SSH access to the Bastion is restricted by the configured source CIDR in the Bastion security group.

Private infrastructure servers can then be accessed through the Bastion, subject to their individual security group rules.

The Bastion module exposes the public IP address as a Terraform output.

### 2.3 Jenkins CI/CD Server

**Terraform directory:** `terraform/jenkins/`

Jenkins provides the Continuous Integration and Continuous Delivery (CI/CD) automation for the BankApp project.

The Jenkins controller is provisioned in a private subnet and does not have a public IP address.

Key configuration details include:

- Jenkins LTS.
- Controller runtime: Java 21.
- BankApp build toolchain: Java 17.
- Maven 3.8.7.
- Git and Docker.
- AWS CLI v2.
- Trivy security scanner.
- Python 3.
- AWS Systems Manager (SSM) for administrative access.
- Encrypted storage and AWS Backup configuration.

Jenkins is accessed through an SSM port-forwarding session rather than direct public access.

The pipeline configuration defines stages for:

1. Source code checkout.
2. Release version preparation.
3. Secret scanning.
4. SonarQube code analysis.
5. Quality gate evaluation.
6. OWASP dependency scanning.
7. Application build and unit testing.
8. Docker image creation.
9. Trivy image scanning.
10. Publishing artifacts to Nexus.
11. Deployment stages and deployment verification.

**Deployment status:** The root Jenkinsfile contains staging and production deployment stages. However, the Jenkins infrastructure documentation identifies outstanding deployment configuration and permissions. Deployment should therefore be treated as pending operational verification.

### 2.4 SonarQube Code Quality Server

**Terraform directory:** `terraform/sonarqube/`

**Owner:** Kachi

SonarQube provides static code analysis and code quality reporting for the BankApp application.

The Terraform configuration defines:

- An Ubuntu 22.04 EC2 instance in a private subnet.
- An internet-facing Application Load Balancer in public subnets.
- Security groups restricting access to the SonarQube service.
- Docker Engine and Docker Compose installation.
- A SonarQube Community LTS container.
- A PostgreSQL 16 container.
- AWS Secrets Manager integration.
- IAM permissions for retrieving and updating required secrets.
- AWS Backup configuration.

The SonarQube application and PostgreSQL database run as Docker containers on the EC2 instance.

**Traffic flow:**

Internet → Application Load Balancer → SonarQube EC2 instance → SonarQube container.

The ALB accepts HTTP traffic on port 80 and forwards requests to port 9000 on the private SonarQube instance.

SSH access to the instance is restricted to the Bastion security group.

The database password and Jenkins integration token are managed using AWS Secrets Manager.

The Terraform configuration defines daily backups with a 14-day retention period.

**TLS note:** The inspected SonarQube configuration defines an HTTP listener on port 80. HTTPS termination and certificate configuration must be verified in the DNS/SSL infrastructure before documenting SonarQube access as HTTPS.

### 2.5 Nexus Artifact Repository

**Terraform directory:** `terraform/nexus/`

Nexus provides artifact storage and Docker image registry services for the CI/CD pipeline.

The inspected Terraform configuration defines:

- An EC2 instance in a private subnet.
- An installation script that installs Java 17 and Nexus Repository.
- A Nexus security group.
- SSH access restricted to the Bastion security group.
- Nexus web access on port 8081 from the VPC.
- Docker registry access on port 8085 from the VPC.

The Nexus private IP address and security group ID are exposed as Terraform outputs.

Jenkins uses Nexus to publish and retrieve build artifacts and container images.

### 2.6 Ansible and Docker Hosts

**Terraform directory:** `terraform/ansible/`

**Owner:** Damian

The Ansible infrastructure supports application configuration and deployment automation.

The inspected Terraform configuration defines:

- An Ansible EC2 server in a private subnet.
- A Docker host EC2 server in a private subnet.
- Ansible installation on the Ansible server.
- Docker installation on the Docker host.
- Security groups controlling SSH and application traffic.
- IAM roles and instance profiles.
- AWS Systems Manager core permissions.
- Encrypted EC2 root volumes.
- IMDSv2 enforcement.

SSH access is restricted to the Bastion and authorised infrastructure security groups.

The Docker host accepts application traffic on port 8080 from the VPC.

The Jenkins pipeline references Ansible for deployment automation. The complete deployment permissions and operational readiness still require verification.

### 2.7 Production Database

**Terraform directory:** `terraform/rds/`

**Owner:** Kachi

The infrastructure inventory supplied by the team identifies the production database as:

- Amazon RDS.
- MySQL 8.4.
- Multi-AZ configuration.

The database is intended to provide the production persistence layer for the BankApp application.

**Pending verification:** RDS instance sizing, subnet group, security group, encryption, backup retention, credentials management and failover settings should be confirmed from the production RDS Terraform configuration.

### 2.8 Staging Database

**Terraform directory:** `terraform/rds-staging/`

**Owner:** Kachi

The infrastructure inventory identifies the staging database as:

- Amazon RDS.
- MySQL 8.4.
- Single-AZ configuration.

The staging database provides a separate environment for application testing and validation before production deployment.

**Pending verification:** Confirm its networking, instance configuration, access rules, backups and credentials management from the staging RDS Terraform configuration.

### 2.9 DNS, SSL and Autoscaling

These components are included in the team's stated infrastructure deployment plan.

**Pending verification:** The relevant Terraform configurations must be inspected to confirm:

- DNS records and domain routing.
- SSL certificate provisioning and HTTPS listeners.
- Application Load Balancer integration.
- Auto Scaling Group configuration.
- Launch templates and scaling policies.
- Health checks and application target registration.

The application domain supplied by the team is:

`bankapp-team11.everythingops.io`

The presence of a domain name in the infrastructure inventory does not, by itself, confirm that DNS resolution or HTTPS is working.

## 3. Infrastructure Deployment Order

The deployment sequence supplied by the infrastructure team is:

1. Bootstrap.
2. Network.
3. Bastion.
4. Jenkins, SonarQube and Nexus.
5. RDS.
6. DNS and SSL.
7. Autoscaling.

This order ensures that shared networking and state management are available before dependent infrastructure stacks are provisioned.

Some components may be provisioned independently after the shared network is ready.

## 4. Terraform State Management

Terraform state is stored remotely in an AWS S3 bucket.

Each infrastructure component uses its own state key to separate its resource management.

| Component | Terraform state key |
|---|---|
| Network | `team11/network/terraform.tfstate` |
| Bastion | `team11/bastion/terraform.tfstate` |
| Jenkins | `team11/jenkins/terraform.tfstate` |
| SonarQube | `team11/sonarqube/terraform.tfstate` |
| Nexus | `team11/nexus/terraform.tfstate` |
| Staging RDS | `team11/staging/rds/terraform.tfstate` |
| Ansible | `team11/ansible-server/terraform.tfstate` |
| RDS production | `team11/rds/terraform.tfstate` |
| Autoscaling | `team11/autoscaling/terraform.tfstate` |
| DNS + SSL | `team11/dns-ssl/terraform.tfstate` |

The Terraform configurations use native S3 state locking through `use_lockfile = true` where configured.

The bootstrap stack creates the shared state bucket and enables versioning, encryption and public access blocking.

Terraform state files should not be committed to GitHub.

## 5. Infrastructure Access

The infrastructure follows a restricted-access model.

- Private EC2 instances should not be accessed through unrestricted public SSH.
- Administrative SSH access to permitted private hosts is routed through the Bastion.
- Jenkins administration uses AWS Systems Manager port forwarding.
- EC2 security groups restrict access between infrastructure components.
- IAM roles and instance profiles provide AWS permissions to authorised instances.

Access requires the appropriate AWS CLI profile, IAM permissions and, where applicable, an EC2 key pair or SSM Session Manager plugin.

## 6. Secrets and Security Management

Sensitive information must not be committed to the Git repository.

The project uses AWS Secrets Manager for sensitive credentials, including the SonarQube database password and Jenkins integration token.

Security practices identified in the infrastructure configurations include:

- Restricting inbound traffic using security groups.
- Using private subnets for application and DevOps servers.
- Using IAM roles and instance profiles.
- Enforcing IMDSv2 on inspected EC2 configurations.
- Encrypting supported EC2 storage volumes.
- Using SSM for controlled administrative access.
- Using Trivy and OWASP Dependency-Check in the CI/CD pipeline.
- Using SonarQube for code quality analysis.

Never commit:

- Private SSH keys (`.pem` files).
- Terraform state files.
- Sensitive `.tfvars` files.
- Credentials or access tokens.
- CSV files containing private keys or credentials.

Security exceptions and approved deviations should be documented in:

- `security/EXCEPTIONS.md`
- `docs/JIRA-SECURITY-GATES.md`

## 7. Repository Structure

The main infrastructure and supporting directories are organised as follows:

| Directory/File | Purpose |
|---|---|
| `terraform/bootstrap/` | Creates the shared Terraform state bucket. |
| `terraform/network/` | Shared VPC, subnets, routing and security groups. |
| `terraform/bastion/` | Administrative jump host. |
| `terraform/jenkins/` | Jenkins CI/CD infrastructure. |
| `terraform/sonarqube/` | SonarQube and PostgreSQL infrastructure. |
| `terraform/nexus/` | Nexus artifact repository infrastructure. |
| `terraform/ansible/` | Ansible server and Docker host infrastructure. |
| `terraform/rds/` | Production database infrastructure. |
| `terraform/rds-staging/` | Staging database infrastructure. |
| `docs/` | Project and architecture documentation. |
| `security/` | Security policies and approved exceptions. |
| `scripts/` | Supporting automation scripts. |
| `src/` | BankApp application source code. |
| `Jenkinsfile` | Main CI/CD pipeline definition. |
| `Dockerfile` | BankApp container build configuration. |
| `pom.xml` | Maven dependencies and build configuration. |

## 8. Prerequisites for Infrastructure Work

Team members working with the infrastructure should have the following, as appropriate to their assigned tasks:

- AWS CLI v2.
- Terraform.
- Git.
- Access to the BankApp GitHub repository.
- An authorised AWS CLI profile (`team11`).
- Appropriate AWS IAM permissions.
- Access to the shared Terraform state bucket.
- An EC2 key pair where SSH access is required.
- AWS Systems Manager Session Manager plugin for SSM-based access.

Terraform commands should be executed from the relevant component directory.

Example:

```bash
cd terraform/network
terraform init
terraform plan
```

Review the plan before applying infrastructure changes.

Do not run `terraform apply` against shared team infrastructure without the appropriate approval.

## 9. Operational Considerations and Known Limitations

The following items require further verification before the infrastructure can be described as fully operational:

1. Production and staging RDS configuration details.
2. DNS records and SSL certificate configuration.
3. Application Auto Scaling configuration.
4. End-to-end Jenkins deployment permissions and configuration.
5. HTTPS configuration for the SonarQube ALB.
6. Actual deployment status of the Terraform-managed infrastructure.
7. Monitoring and alerting implementation across the application environment.

Terraform configuration describes intended resources; successful provisioning, service health and operational readiness must be confirmed independently.

## 10. Related Documentation

- `README.md` – Main BankApp project documentation.
- `docs/bankapp-architecture.drawio` – Editable BankApp architecture diagram.
- `docs/bankapp-architecture.png` – Architecture diagram image.
- `docs/JIRA-SECURITY-GATES.md` – Security gate documentation.
- `security/EXCEPTIONS.md` – Approved security exceptions.
- `terraform/jenkins/README.md` – Jenkins infrastructure and access instructions.