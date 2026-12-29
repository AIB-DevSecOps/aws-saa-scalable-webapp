# Incremental deployment and verification

**Status:** network foundation deployed and verified on 17 December 2026.
The following implementation is an additive extension of that foundation.
The remaining milestones must be applied and tested before being reported
as deployed. This lab uses an authorized personal AWS account.

## Files

- `backend.tf`: S3 remote state declaration (create as shown in the migration guide).
- `lab-options.tf`: options to control cost and scope.
- `web.tf`: NAT, private EC2, SSM instance role, ALB, target group, ASG, scaling policy.
- `app.py`, `user-data.sh.tftpl`: Python demo application and EC2 initialization.
- `database.tf`: optional isolated PostgreSQL with encrypted storage and an AWS-managed master secret.
- `edge.tf`: optional CloudFront distribution and regional WAF on ALB.
- `monitoring.tf`: CloudWatch alarms and SNS alert topic.

Keep these files next to the existing providers.tf, variables.tf, vpc.tf
and outputs.tf. Do not initialize a new empty state if reusing the deployed VPC.

## 1. State migration (once)

Authenticate with an authorized account and confirm the account ID independently.
Back up the existing local state to a private location outside the repository.
Create a dedicated S3 bucket in eu-north-1; block public access, enable versioning
and default SSE-S3 encryption. Create the following local files:

```hcl
# backend.tf — version-controlled
terraform {
  backend "s3" {}
}
```

```hcl
# backend.hcl — do not commit; replace placeholders
bucket              = "your-private-state-bucket"
key                 = "lab/terraform.tfstate"
region              = "eu-north-1"
encrypt             = true
use_lockfile        = true
allowed_account_ids = ["YOUR_ACCOUNT_ID"]
```

`terraform init -migrate-state -backend-config=backend.hcl` then check
`terraform state list`, `terraform output` and a network-only `terraform plan`.
Do not apply if the plan unexpectedly creates or replaces the old resources.

## 2. Web tier

The new Terraform files add a public ALB across two AZs, private application
instances, no public SSH, an SSM role, a NAT path, and a CPU target tracking policy.
Defaults use two EC2 instances and one shared NAT gateway for lab cost control;
set `nat_per_az = true` for two NAT gateways and AZ-independent egress.

Use the same directory and migrated state. Create an ignored local
`lab.auto.tfvars` if changing options. Set `enable_database = false` and
`enable_edge = false` initially. Then:

```bash
terraform fmt -recursive
terraform validate
terraform plan -out=web.tfplan
# Review for unexpected replacements or deletions; confirm costs and account.
terraform apply web.tfplan
terraform output
aws elbv2 describe-target-health --target-group-arn "$(terraform output -raw target_group_arn)"
curl -fsS "$(terraform output -raw alb_url)/health"
curl -fsS "$(terraform output -raw alb_url)/"
```

Wait until two targets are healthy. Check that the EC2 instances have no public
IPv4 address and are available through SSM. Review ASG Activity and the CloudWatch
alarms in the console. For bootstrap issues use SSM and inspect
`/var/log/cloud-init-output.log` and `sudo journalctl -u manara`.

## 3. Database

After checking available service permissions, credits and pricing, update the
same ignored `lab.auto.tfvars` with `enable_database = true`. Multi-AZ is the
default; use `rds_multi_az = false` only if a single-AZ lab is acceptable, and
document the limitation. Instance class is configurable.

Run a new plan and apply, then wait for the instance refresh to complete and
check the RDS instance is available, not public and encrypted. Verify
`curl -fsS "$(terraform output -raw alb_url)/db"` returns
`{"database": "connected", "query": "SELECT 1"}`.

The app runs a read-only connectivity check using the RDS-managed master secret.
This is a demo compromise: production should provision a separate least-privilege
database user, authenticate requests, and replace the master-secret access.
The database has no real user data. Lab cleanup intentionally skips a final
snapshot; use production-grade backups and deletion protection for real data.

## 4. Edge, monitoring and testing

Set `enable_edge = true` while keeping the other chosen options unchanged.
Review and apply a fresh plan. Wait for CloudFront status Deployed; the output is
an HTTPS distribution URL. WAF is regional and protects the ALB origin.
The public ALB still accepts HTTP directly. This lab has no owned domain or
ACM certificate, so origin TLS, origin-only access controls and Route 53 are
future production improvements. Static CSS is cached; dynamic paths are not.

Optionally set `alert_email` to an address you own in the ignored local vars
file and confirm the SNS subscription. Alarms exist even if no email is subscribed.
CloudWatch log shipping, Route 53 and CI/CD deployment automation are additional
improvements, not claimed as completed.

Test the live app and record actual evidence:
- [ ] S3 private bucket, versioning, encryption, remote state and no-change plan.
- [ ] Two healthy targets, private EC2 and successful SSM connection.
- [ ] ALB URL and health endpoint return HTTP 200.
- [ ] ASG Activity shows normal launches; optional replacement test shows recovery.
- [ ] RDS available/private/encrypted; record if Multi-AZ or Single-AZ.
- [ ] /db returns successful SELECT 1 after database deployment.
- [ ] CloudFront HTTPS returns 200, WAF association confirmed.
- [ ] CloudWatch alarms exist; SNS subscription confirmed if configured.

For a controlled resilience test in the personal lab, terminate one ASG instance
only after confirming the group has two healthy targets. Observe service continuity
and replacement. Do not run uncontrolled load tests.

## 5. Submission

Commit source files, lock file, sanitized screenshots, the architecture and updated
README. Mark only evidence-backed stages as deployed. Exclude state, state backups,
saved plans, account-specific backend.hcl, tfvars, credentials and company details.
Manual GitHub upload does not follow .gitignore automatically. If the repository
uses a flat layout, upload alongside existing .tf files and update relative links.

Optional CI: upload the provided workflow template at
`.github/workflows/terraform.yml`. It validates source without AWS credentials and
does not deploy. Adjust working directory only if using a nested Terraform layout.

## 6. Cleanup

Billable resources include NAT, public IPv4, ALB, EC2, EBS, RDS, WAF, alarms,
CloudFront traffic and secrets. Free-plan eligibility varies. Do not upgrade or
continue if the costs or permissions cannot be confirmed. In the correct personal
account and state, after the demo use `terraform plan -destroy -out=destroy.tfplan`,
review it carefully, and `terraform apply destroy.tfplan` only after deciding to
remove the lab. Keep the S3 state bucket until all managed AWS resources have been
removed. Check Billing, residual snapshots, EIPs and S3 storage afterwards.
