# DBA-53 Acceptance Criteria Comparison

| # | Acceptance Criterion | Current Status | Verification / Evidence |
| :- | :--- | :--- | :--- |
| 1 | Production RDS is provisioned using reusable Terraform modules | Gap / Documented | Root config in `terraform/rds/main.tf` (note if module extraction/state-mv is deferred for `0 destroy`) |
| 2 | Production and staging have separate database instances and secrets | Partial / Verify | `logs/secrets-inventory.txt` (names only) + separate state/instance from DBA-52 |
| 3 | Production database is not publicly accessible | Verified in config | `logs/prod-rds-config.json` (`PubliclyAccessible: false`) + `screenshots/prod-rds-connectivity.png` |
| 4 | Multi-AZ is enabled for the high-availability deployment exercise | Verified in config | `logs/prod-rds-config.json` (`MultiAZ: true`) + `screenshots/prod-rds-configuration.png` |
| 5 | Storage encryption, automated backups and deletion protection are enabled | Updated / Verify | `deletion_protection = true` in `terraform/rds/main.tf`, `logs/prod-rds-snapshots.txt`, `logs/terraform-apply.log` |
| 6 | Production access is restricted to approved application resources and operators | Verified in config | `logs/prod-rds-sg.json` (`tcp/3306` scoped to app SG; `allow_bastion_access = false`) |
| 7 | A controlled failover test demonstrates application reconnection | Pending app (DBA-37) | RDS failover referenced from DBA-50 (`95s` RTO); app reconnection pending DBA-37 |
| 8 | Production infrastructure changes require approval | Process / PR gate | PR review & `terraform plan` output (no committed `.tfplan` binary) |
