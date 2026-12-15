# Route 53 and ACM – Team 11

## 1. Overview

This Terraform module provisions DNS delegation and an AWS Certificate Manager (ACM) wildcard certificate for the Team 11 Digital Banking Application.

**Domain:** `bankapp-team11.everythingops.io`

**AWS Region:** `eu-west-3`

**Terraform module:** `terraform/dns-ssl`

## 2. Infrastructure provisioned

| Resource | Purpose |
|---|---|
| Route 53 hosted zone | Creates an isolated DNS zone for Team 11. |
| Route 53 NS record | Delegates DNS authority from the parent `everythingops.io` zone. |
| ACM certificate | Requests a wildcard certificate for Team 11's subdomain. |
| ACM validation CNAME | Proves domain ownership through DNS validation. |
| ACM certificate validation | Waits for ACM to validate and issue the certificate. |
| BankApp Route 53 Alias record | Conditionally points `app.bankapp-team11.everythingops.io` to the BankApp ALB. |
| SonarQube Route 53 Alias record | Conditionally points `sonar.bankapp-team11.everythingops.io` to the SonarQube ALB. |

The two ALB Alias records are implemented in Terraform but are not created while their respective ALB input variables are `null`.

### Hosted zone

Hosted zone ID: `Z0880888333Z2N4J11137`

The parent hosted zone delegates authority to these nameservers:

- `ns-1521.awsdns-62.org`
- `ns-164.awsdns-20.com`
- `ns-1647.awsdns-13.co.uk`
- `ns-517.awsdns-00.net`

### SSL/TLS certificate

**Certificate domain:**

`*.bankapp-team11.everythingops.io`

**Certificate ARN:**

`arn:aws:acm:eu-west-3:275755767148:certificate/151c8d22-bc2b-4fe2-a615-b1b15c48b85e`

**Validation method:** DNS

**Last verified status:** ISSUED (11 December 2026).

The wildcard certificate covers one-level subdomains, such as `app.bankapp-team11.everythingops.io`. It does not cover the zone apex or deeper nested subdomains.

The ACM validation CNAME should remain in Route 53 to support managed certificate renewal.

## 3. Terraform configuration

The module uses an S3 remote backend:

- State bucket: `team11-digital-banking-tfstate-275755767148-eu-west-3`
- State key: `team11/dns-ssl/terraform.tfstate`
- Region: `eu-west-3`
- State encryption: enabled
- S3 state locking: enabled through `use_lockfile`

The module uses the AWS provider and the `team11` AWS CLI profile.

### ALB input variables

The module accepts two optional object variables:

- `bankapp_alb`
- `sonarqube_alb`

Each variable contains:

- `dns_name`: The DNS name assigned to the Application Load Balancer.
- `canonical_hosted_zone_id`: The canonical hosted zone ID of the Application Load Balancer.

Both variables default to `null`. This allows the DNS configuration to be validated and planned while the corresponding load balancers are unavailable.

When the actual ALB details become available, the appropriate variable can be populated to enable its Alias record.

## 4. Verification

The following checks were performed during implementation:

### Terraform formatting

```bash
terraform -chdir=terraform/dns-ssl fmt -check
```

Result: Passed.

### Terraform configuration validation

```bash
terraform -chdir=terraform/dns-ssl validate
```

Result:

```text
Success! The configuration is valid.
```

### Previous infrastructure verification

The previously provisioned infrastructure was verified using:

```bash
terraform state list
```

The original five resources were present in Terraform state.

The previous Terraform plan reported:

```text
No changes. Your infrastructure matches the configuration.
```

DNS delegation was also checked using:

```bash
nslookup -type=NS bankapp-team11.everythingops.io 8.8.8.8
```

The query returned the four delegated AWS nameservers.

The ACM certificate was inspected using:

```bash
aws acm describe-certificate
```

Its status was confirmed as `ISSUED`.

**Note:** The previous no-changes plan predates the addition of the conditional ALB Alias resources. A new plan must be reviewed when the ALB input values are available.

## 5. Outstanding integration work

The Route 53 Alias record configurations are ready. The following integration work remains:

- Obtain the BankApp ALB DNS name and canonical hosted zone ID from the BankApp infrastructure outputs.
- Obtain the SonarQube ALB DNS name and canonical hosted zone ID from the SonarQube infrastructure outputs.
- Supply these values through the `bankapp_alb` and `sonarqube_alb` Terraform variables.
- Run and review Terraform plans before applying the Alias records.
- Configure the ALB HTTPS listeners using the issued ACM certificate.
- Configure HTTP-to-HTTPS redirection where required.
- Test DNS resolution and HTTPS connectivity once the application infrastructure is available.

The previous SonarQube ALB was removed during the academy infrastructure cleanup. Its replacement must be provisioned before its DNS Alias can be created.

The DNS/SSL module does not provision or modify the application or SonarQube load balancers. Those resources are managed by their respective infrastructure owners.

## 6. Security and operational notes

- Do not commit AWS credentials, access keys, or secrets to Git.
- Keep the ACM DNS validation CNAME records in place for managed renewal.
- Confirm the target ALB and its ownership before changing listeners or DNS records.
- The ACM certificate being issued does not, by itself, make the application available over HTTPS.
- Review Terraform plans before applying infrastructure changes.
- Do not apply the ALB Alias records until the corresponding load balancers have been recreated and their actual outputs confirmed.