# AIB | Scalable Web Application on AWS

**AWS Solutions Architect – Associate | Manara Graduation Project | Project 1**  
**Author:** Anas Iben Ayad (AIB)  
**Deployment region:** Stockholm — eu-north-1  
**Implementation:** Terraform, AWS CLI, GitHub  
**Verification date:** 29 December 2026

[Live HTTPS demonstration](https://db239qxqxsv3e.cloudfront.net) · [Health check](https://db239qxqxsv3e.cloudfront.net/health) · [Database connectivity test](https://db239qxqxsv3e.cloudfront.net/db)

The core three-tier application was deployed and verified on 29 December 2026. The demo may be taken offline after assessment to control AWS costs.

## Solution architecture — deployed lab

![AIB deployed AWS architecture](deployed-architecture.png)

Internet users access a CloudFront distribution over HTTPS. Its origin is the public AIB Application Load Balancer in two Availability Zones. A regional AWS WAF Web ACL is associated with that ALB. The load balancer forwards HTTP requests to private EC2 instances through a target group on port 8080. The EC2 instances are managed by an Auto Scaling Group and communicate with an isolated, encrypted RDS PostgreSQL Multi-AZ instance. Secrets Manager manages the RDS master credential. Infrastructure code is version-controlled; Terraform state is stored in a secured, versioned S3 backend with native locking.

## Requirements and implementation

| Area | Implementation | Verification |
|---|---|---|
| VPC and subnet routing | VPC across 2 AZs, 6 subnets, IGW, route tables | Deployed; network initially had 19 managed resources |
| NAT egress | One NAT gateway and Elastic IP, shared by both private application subnets | Deployed |
| Security | ALB SG permits HTTP, application SG accepts only ALB on 8080, database SG accepts only app SG on 5432 | Deployed; default VPC NACL retained |
| Compute | Amazon Linux 2023, EC2 t3.micro; private IP only; IMDSv2; encrypted EBS | Two healthy targets confirmed |
| Availability and scaling | ASG min 2, desired 2, max 3; CPU target tracking at 50%; rolling launch template refresh | Policy created; two AZs verified; load-triggered scaling not yet tested |
| ALB | Internet-facing ALB across 2 public subnets; health endpoint /health | HTTP 200 verified |
| RDS | PostgreSQL, db.t4g.micro, 20 GB encrypted storage, Multi-AZ, private subnets | Available, Multi-AZ true, public false; database query verified |
| Secrets Manager | RDS-managed master secret; EC2 role limited to lab database secret | Application SELECT 1 succeeded |
| CloudFront | HTTPS viewer connection, static CSS cache behavior, no-cache dynamic behavior | Distribution Deployed; /health and /db verified over HTTPS |
| WAF | Regional Web ACL and AWS managed common rule group | Association to ALB verified |
| CloudWatch / SNS | Two alarms and SNS alert topic; dashboard definition separately included | Alarms/topic deployed; dashboard and actual email notification require verification |
| SSM | EC2 role with AmazonSSMManagedInstanceCore | Role deployed; interactive access test not recorded yet |
| Route 53 | Custom domain / alias and DNS health checks | Not deployed; requires an owned domain and DNS setup |
| Terraform S3 backend | Private bucket, versioning, AES256 encryption, native state locking | Migration verified: same 19 network resources and no drift |

## Network design

| Tier | AZ A | AZ B | Routing |
|---|---|---|---|
| Public | 10.0.1.0/24 | 10.0.2.0/24 | Internet Gateway; public ALB, NAT in AZ A |
| Private application | 10.0.11.0/24 | 10.0.12.0/24 | NAT gateway outbound |
| Private database | 10.0.21.0/24 | 10.0.22.0/24 | VPC local routes only |

VPC CIDR: 10.0.0.0/16. DNS support and hostnames enabled. Application instances do not have public IPv4 addresses. No public SSH or PostgreSQL ingress is configured.

## Application and proof of function

The Python demo is intentionally small and stores no user data. It displays the serving EC2 hostname and provides a health check and a read-only database connectivity test.

```bash
curl -fsS https://db239qxqxsv3e.cloudfront.net/health
# {"status":"healthy"}

curl -fsS https://db239qxqxsv3e.cloudfront.net/db
# {"database": "connected", "query": "SELECT 1"}
```

These responses were observed after the CloudFront distribution reached Deployed on 29 December 2026. The ALB was renamed to aib-saa-alb, then the instances were refreshed to launch template version 2 to deploy the AIB branding and database configuration. Both instances were confirmed InService and Healthy in separate AZs.

See [deployment evidence](deployment-validation.md) for redacted results and remaining operational checks.

## Repository layout

The repository uses a flat Terraform root:

```text
.
├── README.md
├── deployed-architecture.png
├── deployment-validation.md
├── MANARA-DEPLOYMENT.md
├── .gitignore
├── .terraform.lock.hcl
├── providers.tf
├── variables.tf
├── vpc.tf
├── outputs.tf
├── backend.tf
├── lab-options.tf
├── web.tf
├── database.tf
├── edge.tf
├── monitoring.tf
├── dashboard.tf
├── app.py
├── user-data.sh.tftpl
└── .github/workflows/terraform.yml
```

The dashboard and GitHub Actions validation workflow are provided as additional code; confirm their deployment/run before claiming them as verified.

## Reproduce the deployment

Use a dedicated authorized AWS sandbox. Terraform 1.17.3 and AWS provider 6.75.0 were used for the verified deployment. The dependency lock file pins the provider. Authenticate with short-lived AWS credentials, verify the account and configure the region.

```bash
export AWS_REGION=eu-north-1
export AWS_DEFAULT_REGION=eu-north-1
read -rp "Authorized AWS account ID: " TF_VAR_expected_account_id
export TF_VAR_expected_account_id
aws sts get-caller-identity
```

Bootstrap a dedicated S3 state bucket separately (block public access, versioning, SSE-S3). Create an ignored local backend.hcl with the correct bucket, key, region, account allow-list, encrypt = true and use_lockfile = true. **Never use an empty state for an existing deployment.** For migration, back up the state outside the repository first and use terraform init -migrate-state only once.

For the deployed lab, the local ignored lab.auto.tfvars contains:

```hcl
enable_database   = true
enable_edge       = true
nat_per_az        = false
rds_multi_az      = true
db_instance_class = "db.t4g.micro"
```

The optional alert_email variable allows an SNS email subscription; use an address you own and confirm the subscription. For lower initial cost, enable the web tier first, then database, then edge as described in MANARA-DEPLOYMENT.md.

```bash
terraform init -backend-config=backend.hcl
terraform fmt -recursive
terraform validate
terraform plan -out=lab.tfplan
# Review the plan, AWS account, permissions and costs before applying.
terraform apply lab.tfplan
terraform output
```

Verification-only CI uses terraform init -backend=false and terraform validate; it does not deploy or require AWS credentials. Plans and state must never be published.

## Operational lessons learned

- **Remote state migration:** an intermediary proxy produced S3 SignatureDoesNotMatch errors with Terraform although AWS CLI could read the state. CloudShell read the same S3 state and returned a no-change plan. No network resources were recreated.
- **Auto Scaling initialization:** the new AWS-linked Auto Scaling role initially failed during instance launch. AWS retried successfully after approximately one minute. After independently verifying two healthy targets and HTTP 200, the Terraform taint marker was removed and the remaining scaling policy was applied.
- **Database rollout:** the old application returned HTTP 503 during the rolling update. Both instances later used launch template version 2 and the database check returned HTTP 200.

## Production improvements and limitations

This is a functioning educational lab, not a fully hardened production system:

- One NAT gateway reduces cost but creates an AZ egress dependency. Set nat_per_az = true for independent egress paths.
- Route 53, a custom domain and ACM are not yet provisioned. The CloudFront default certificate secures viewer traffic; CloudFront-to-ALB currently uses HTTP, and the ALB remains directly reachable. Production should enforce end-to-end TLS and restrict origin access.
- The demo uses a read-only SQL connectivity query with the managed master secret. Production should create a separate least-privilege application DB role, add authentication and request rate limits, and avoid exposing internal hostnames.
- The default network ACL is retained. The security groups are the primary isolation mechanism.
- The regional WAF common rule group provides a baseline, not complete coverage of all OWASP risks. No adversarial WAF effectiveness test is claimed.
- RDS Multi-AZ activation is verified, but a controlled failover test has not been performed. Load-driven scale-out/scale-in, cache-hit measurement, SSM session and SNS email delivery also require explicit testing.
- Lab teardown settings skip the final RDS snapshot; production needs a deliberate retention and recovery policy.

## Cost and cleanup

NAT, public IPv4, ALB, EC2, EBS, RDS Multi-AZ, WAF, CloudFront, Secrets Manager and monitoring may incur charges. Check credits and actual usage in AWS Billing. Keep the demo available only as long as needed for evaluation.

After assessment, with the correct account and complete remote state, review terraform plan -destroy before applying the destruction plan. Do not remove the state bucket before all managed infrastructure is removed. Review retained snapshots, EIPs and S3 storage afterwards.

## References

- [AWS Well-Architected Framework](https://docs.aws.amazon.com/wellarchitected/latest/framework/welcome.html)
- [Amazon VPC](https://docs.aws.amazon.com/vpc/)
- [Elastic Load Balancing](https://docs.aws.amazon.com/elasticloadbalancing/)
- [Amazon EC2 Auto Scaling](https://docs.aws.amazon.com/autoscaling/ec2/userguide/)
- [Amazon RDS Multi-AZ](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/Concepts.MultiAZ.html)
- [Amazon CloudFront](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/)
- [Terraform S3 backend](https://developer.hashicorp.com/terraform/language/backend/s3)
