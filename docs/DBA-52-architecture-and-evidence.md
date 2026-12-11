# DBA-52: Provision Amazon RDS MySQL for Staging Using Terraform

## 1. Architecture Summary
* **Database Engine:** Amazon RDS for MySQL `8.4` (`team11-staging-bankapp-db`) in `eu-west-3`.
* **High Availability & Network:** Deployed via DB subnet group `team11-staging-bankapp-db-subnet-group` across private subnets in multiple Availability Zones with `multi_az = true` and `publicly_accessible = false`.
* **Security & Encryption:** Security group `team11-staging-bankapp-rds-sg` allows TCP port `3306` only from the BankApp application security group (`application_security_group_id`), with optional temporary bastion access controlled via `allow_bastion_access` (default `false`). `gp3` storage (`20 GiB` initial, `100 GiB` max autoscaling) is encrypted at rest (`storage_encrypted = true`), automated backups are retained for `7` days, and `require_secure_transport = 1` enforces TLS connections.
* **Secrets & Application Integration:** A 24-character random password and connection metadata (`engine`, `host`, `port`, `dbname`, `username`, `password`, `jdbc_url`) are stored in AWS Secrets Manager under `team11/staging/rds/bankapp-credentials`. Spring Boot reads connection details from environment variables sourced from Secrets Manager (`application-staging.yml`).

## 2. Verification & Evidence Checklist for Jira
1. **Terraform Validation & Provisioning:**
   * Run `terraform init`, `terraform validate`, `terraform plan -var-file=staging.tfvars`, and `terraform apply -var-file=staging.tfvars`.
   * Attach terminal output showing clean apply and non-sensitive outputs (`rds_endpoint`, `rds_multi_az`, `rds_security_group_id`, `db_credentials_secret_name`).
2. **Network & Security Verification:**
   * Confirm in AWS Console / CLI that `PubliclyAccessible` is `false`, `StorageEncrypted` is `true`, `MultiAZ` is `true`, and port `3306` ingress only references the approved application security group.
   * Confirm `require_secure_transport` is enabled (`ON`) in MySQL.
3. **Spring Boot Staging Integration & Smoke Tests:**
   * Inject secret values into staging environment variables (`DB_HOST`, `DB_NAME`, `DB_USERNAME`, `DB_PASSWORD`, `DB_JDBC_URL`) and start BankApp with `--spring.profiles.active=staging`.
   * Attach health check, database connectivity/CRUD integration test, and smoke test logs/screenshots to `DBA-52`.
4. **Git & Review:**
   * Commit changes to Git, open a Pull Request for review, link the PR and commit hash to `DBA-52`, and mark `DBA-52` Done once verified.
