# Team11 Jenkins operations

This directory provisions and configures the private Jenkins controller for BankApp.
It is deliberately separate from the application deployment controller.

## Current environment

| Item | Value |
|---|---|
| AWS account / region | `275755767148` / `eu-west-3` |
| Shared VPC | `team11-digital-banking-vpc` (`vpc-0b1841fc77b1c66ec`) |
| Private subnet | `subnet-0b9558825fcc82938` (`eu-west-3a`) |
| Instance | `i-0e5ed8e975f3612f5` (`t3.medium`, 2 vCPU / 4 GiB RAM) |
| Jenkins | LTS `2.580.3` |
| Controller runtime | Java 21, required by this Jenkins LTS |
| BankApp build runtime | JDK 17 (`java` tool and `/etc/profile.d/bankapp-jdk.sh`) |
| Build tools | Maven `3.8.7`, Git, Docker, AWS CLI v2, Trivy, Python 3 |
| Storage | 50 GiB encrypted gp3 root volume, retained on termination |
| Backup | AWS Backup daily at 02:00 UTC, 7-day retention |
| Access | AWS Systems Manager port forwarding only; no public IP or inbound rules |

The controller binds Jenkins to `127.0.0.1:8080`. The security group has no inbound
rules. Administrative access is controlled by IAM permissions for Systems Manager;
there is no SSH key and no inbound SSH. Every taggable resource has
`Owner = delightsome`.

## Files

| File | Purpose |
|---|---|
| `versions.tf` | Terraform/provider versions and shared S3 backend |
| `variables.tf` | Region, existing VPC/subnet, AMI, instance size and backup retention |
| `main.tf` | EC2, security group, IAM instance profile, AWS Backup |
| `user_data.sh` | OS packages, Jenkins, JDK 17 build tooling and JCasC setup |
| `jenkins.yaml` | Repeatable Jenkins system/tool configuration |
| `outputs.tf` | Instance ID, private IP and access commands |
| `jenkins-access.sh` | Opens the local browser tunnel through SSM |
| `plan.tfplan` | Local plan output; ignored by Git |

The Terraform state key is `team11/jenkins/terraform.tfstate` in the existing
Team11 state bucket. The bucket is versioned, encrypted and private. Terraform
uses S3 locking. No credentials or secret values belong in these files.

## Secure browser access

Prerequisites: AWS CLI v2, permission to use SSM Session Manager for this instance,
and the AWS Session Manager plugin. The repository has a user-local copy when
`.tools/bin/session-manager-plugin` is present; it is not committed.

```bash
cd terraform/jenkins
./jenkins-access.sh "$(terraform output -raw instance_id)"
```

Keep that terminal open and browse to <http://127.0.0.1:8080>.

Administrator username:

```bash
aws ssm get-parameter \
  --region eu-west-3 \
  --name /team11/jenkins/admin-username \
  --query Parameter.Value --output text
```

Administrator password (only run this locally when needed; do not save or share it):

```bash
aws ssm get-parameter \
  --region eu-west-3 \
  --name /team11/jenkins/admin-password \
  --with-decryption --query Parameter.Value --output text
```

Both parameters are owned by Team11. The password is an SSM `SecureString`, not a
repository value. Anonymous access and self-registration are disabled. Only users
with an authorized AWS identity can open the network tunnel, and only authenticated
Jenkins users can access the application. The initial security model has a single
administrator; add named accounts only when required and avoid sharing them.

## Installed plugins and tools

Installed directly: `workflow-aggregator`, `git`, `github`, `credentials-binding`,
`config-file-provider`, `sonar`, `jacoco`, `junit`, `htmlpublisher`,
`docker-workflow`, `ws-cleanup`, `timestamper`, `maven-plugin`, `jdk-tool`,
`matrix-auth`, and `configuration-as-code`. Dependencies were installed by Jenkins.

`jenkins.yaml` configures:

- JDK tool name `java` -> `/usr/lib/jvm/java-17-openjdk-amd64`
- Maven tool name `maven` -> `/usr/share/maven`
- One executor to keep the controller within its 4 GiB memory budget

To reapply the non-secret tool configuration:

```bash
cd terraform/jenkins
java -jar jenkins-cli.jar -s http://127.0.0.1:8080/ \
  -http -auth @/path/to/local-auth-file apply-configuration < jenkins.yaml
```

The CLI authentication file is temporary and must be mode `600`; never commit it.

## BankApp pipelines

### Smoke test

`BankApp-Smoke` was created for the first server test. It checks out
`feature/demo-jenkins`, runs `mvn clean verify`, publishes JUnit results and archives
the JAR. It has no Nexus, SonarQube, AWS deployment or secret dependencies.

Result: build `#1` succeeded in 78 seconds with 26 tests, 0 failures, 0 skipped,
and archived `bankapp.jar`.

`ci/Jenkinsfile.smoke` is the source-controlled version of this test pipeline. After
these changes are pushed, configure a Pipeline-from-SCM job with:

- Repository: `https://github.com/CloudHight/Bankapp-Application-Repo.git`
- Branch: the intended release/feature branch
- Script path: `ci/Jenkinsfile.smoke`

### Full CI/CD

The root `Jenkinsfile` runs CI by default. Deployment stages are disabled unless
`DEPLOY_ENABLED=true` and all required Team11 deployment parameters are supplied.

CI stages: checkout, release version, Maven verification, SonarQube analysis and
quality gate, OWASP Dependency-Check, Docker build, Trivy scan, Nexus artifact/image
publication and release metadata.

The following are **not yet configured** and must be entered through the Jenkins UI
or a secure deployment process, never in Git:

| Item | Jenkins ID/location |
|---|---|
| Nexus username/password | Credential `nexus-cred` |
| Maven settings | Managed file `nexus-maven-settings` (start from `ci/settings.xml`) |
| NVD API key | Secret-text credential `nvd-key` |
| SonarQube server | Server name `sonarqube` in Jenkins system configuration |
| Team11 deployment controller | Build parameters such as `DEPLOYMENT_CONTROLLER_NAME`, URL and naming prefixes |

Do not enable deployment until the new Team11 controller exists and its IAM policy
has been added. The current Jenkins instance role has no deployment-command
permissions and cannot use the old deployment environment.

## Backup

The AWS Backup plan `team11-bankapp-jenkins-daily` selects the EC2 instance by ARN.
It runs at 02:00 UTC and deletes recovery points after seven days. The plan and
recovery points are tagged `Owner = delightsome`.

List recent recovery points:

```bash
aws backup list-recovery-points-by-backup-vault \
  --region eu-west-3 \
  --backup-vault-name team11-bankapp-jenkins-vault \
  --query 'RecoveryPoints[].{Created:CreationDate,Status:Status,Arn:RecoveryPointArn}' \
  --output table
```

An on-demand backup should also be taken before upgrades, plugin changes or other
risky maintenance. Restore drills should confirm that the restored instance can
start Jenkins, read `JENKINS_HOME`, and run `BankApp-Smoke`.

## Recovery

### Restart or replace the controller

```bash
cd terraform/jenkins
terraform init
terraform plan
terraform apply
```

Terraform reuses the existing VPC, subnet and IAM configuration. The root volume
is retained on termination, but a normal `terraform apply` does not restore a
failed instance's data. Use an AWS Backup recovery point for that.

### Restore Jenkins home from AWS Backup

1. Open AWS Backup in `eu-west-3` and select
   `team11-bankapp-jenkins-vault`.
2. Choose the latest usable recovery point and start an EC2 restore.
3. Restore into the existing Team11 private subnet. Attach
   `team11-bankapp-jenkins-sg` and `team11-bankapp-jenkins-profile`.
4. Keep the instance private: no public IP, key pair or inbound SSH/8080 rules.
5. Wait for Systems Manager to show the instance as online.
6. Start the SSM tunnel and verify login, installed jobs and `BankApp-Smoke`.
7. If the restore created a replacement instance, update the Terraform state or
   imported resource before running another apply. Do not leave two controllers
   running against the same data.

`JENKINS_HOME`, including job history, credentials and plugin data, is on the
backed-up root volume. If a full restore is not possible, recreate the server with
Terraform, restore `JENKINS_HOME` onto the new volume, and reapply `jenkins.yaml`.

### Configuration-only recovery

If Jenkins starts but its tool configuration is lost, open the tunnel and apply
`jenkins.yaml` using the CLI command shown above. Reinstall the plugin list and
re-enter external credentials from secure sources. Credentials are not stored in
Terraform or this repository.

## Cost control and cleanup

Stop the controller when it is not needed; EBS and backup storage charges continue:

```bash
aws ec2 stop-instances --region eu-west-3 --instance-ids i-0e5ed8e975f3612f5
aws ec2 start-instances --region eu-west-3 --instance-ids i-0e5ed8e975f3612f5
```

Wait for the instance and SSM to become ready before opening the tunnel.

To permanently remove the environment, first disable EC2 termination protection,
then remove backup recovery points if the vault must be deleted, and finally run
`terraform destroy`. Review the destroy plan carefully. Do not delete the shared
VPC, Terraform state bucket or any other team's resources.
