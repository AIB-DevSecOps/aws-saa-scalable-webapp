# AIB | Scalable Web Application on AWS

**AWS Solutions Architect – Associate | Manara Graduation Project | Project 1**  
**Author:** Anas Iben Ayad (AIB)  
**AWS Region:** Stockholm (`eu-north-1`)  
**Infrastructure as Code:** Terraform  
**Status:** Core infrastructure deployed and validated; Terraform CI passing  
**Last verification:** 29 December 2026

[![Terraform validation](https://github.com/AIB-DevSecOps/aws-saa-scalable-webapp/actions/workflows/terraform.yml/badge.svg)](https://github.com/AIB-DevSecOps/aws-saa-scalable-webapp/actions/workflows/terraform.yml)

[Live HTTPS demo](https://db239qxqxsv3e.cloudfront.net/) · [Health check](https://db239qxqxsv3e.cloudfront.net/health) · [Database connectivity test](https://db239qxqxsv3e.cloudfront.net/db) · [CI results](https://github.com/AIB-DevSecOps/aws-saa-scalable-webapp/actions)

## 1. Project overview

This project implements a scalable, highly available three-tier web application on AWS. It demonstrates networking, load balancing, compute scaling, database isolation, edge delivery, infrastructure security, monitoring, and Infrastructure as Code.

A simple Python web application displays the serving EC2 instance and provides health and database connectivity endpoints. All application instances and the database are deployed in private subnets across two Availability Zones. The internet-facing load balancer and the NAT Gateway are placed in public subnets.

## 2. Solution architecture

![AIB deployed AWS architecture](deployed-architecture.png)

[Editable Draw.io architecture source](architecture/aib-aws-architecture.drawio)

The diagram represents the deployed lab, including its cost and security trade-offs.

- **Presentation tier:** Amazon CloudFront delivers HTTPS traffic to the internet-facing Application Load Balancer (ALB). A regional AWS WAF Web ACL is associated with the ALB.
- **Application tier:** The ALB forwards requests to EC2 instances on TCP port 8080. The instances run in private subnets and are managed by an Auto Scaling Group (ASG).
- **Data tier:** An encrypted, private Amazon RDS PostgreSQL Multi-AZ instance provides the database. AWS Secrets Manager manages the RDS master credential.
- **Operations:** AWS Systems Manager, CloudWatch dashboards and alarms, and Amazon SNS support administration and monitoring.
- **Infrastructure management:** Terraform uses a private, versioned and encrypted Amazon S3 remote state backend with native state locking. GitHub Actions validates the source code.

### Network design

The custom project VPC uses **10.0.0.0/16** in two Availability Zones. It is separate from any AWS default VPC.

| Tier | eu-north-1a | eu-north-1b | Routing |
|---|---|---|---|
| Public | 10.0.1.0/24 | 10.0.2.0/24 | Internet Gateway; public ALB; NAT Gateway in AZ A |
| Private application | 10.0.11.0/24 | 10.0.12.0/24 | Shared NAT Gateway for outbound traffic |
| Private database | 10.0.21.0/24 | 10.0.22.0/24 | VPC-local routes only |

Four explicitly managed route tables and the automatically created main route table are present. No public SSH or PostgreSQL ingress is configured.

## 3. AWS services and design decisions

| AWS service | Implementation |
|---|---|
| Amazon VPC | One dedicated VPC, six subnets, two Availability Zones, DNS support |
| Internet / NAT Gateway | Internet Gateway for public subnets; one shared NAT Gateway for private application egress |
| EC2 | Amazon Linux 2023, t3.micro instances, private IPs, IMDSv2 and encrypted EBS |
| Auto Scaling | Minimum 2, desired 2, maximum 3; CPU target-tracking policy at 50% |
| ALB | Internet-facing load balancer across both public subnets; HTTP listener; target group health check at `/health` |
| RDS | PostgreSQL, db.t4g.micro, 20 GB encrypted storage, Multi-AZ, no public access |
| Security Groups | ALB HTTP ingress; EC2 port 8080 only from ALB SG; database port 5432 only from application SG |
| Secrets Manager | RDS-managed master secret; EC2 role authorized to read the lab database secret |
| AWS WAF | Regional Web ACL with AWS managed common rules; associated with ALB |
| CloudFront | HTTPS viewer connection, static CSS cache behavior, uncached dynamic endpoints |
| Systems Manager | EC2 instance role enables SSM management; no public SSH |
| CloudWatch | Dashboard `aib-saa-overview`, target health and error alarms, CPU and DB metrics |
| SNS | Alert topic for operational notifications; email delivery not yet verified |
| S3 | Private encrypted and versioned Terraform remote state with locking |
| Route 53 | Custom domain, alias records and DNS health checks are not deployed in this lab |

## 4. Deployment validation

The following results were observed on **29 December 2026**.

| Verification | Result |
|---|---|
| HTTPS application via CloudFront | Operational |
| `GET /health` | HTTP 200; healthy |
| `GET /db` | HTTP 200; PostgreSQL connected, SELECT 1 |
| ALB target health | Two healthy targets, one per AZ |
| RDS configuration | Available, PostgreSQL, Multi-AZ enabled, encrypted, not publicly accessible |
| Systems Manager | Both EC2 instances registered and Online |
| AWS WAF | Web ACL associated with the ALB |
| CloudFront | Distribution Deployed |
| CloudWatch | Dashboard deployed with real ALB, EC2 and RDS metrics |
| Terraform final plan | No changes; deployed resources match the configuration |
| GitHub Actions | Terraform validation completed successfully (run #8, commit fbe5ef5) |

### Live application checks

```bash
curl -fsS https://db239qxqxsv3e.cloudfront.net/health
# {"status":"healthy"}

curl -fsS https://db239qxqxsv3e.cloudfront.net/db
# {"database":"connected","query":"SELECT 1"}
```

These endpoints demonstrate basic availability and database connectivity, not a full application performance or security test.

### VPC resource map

![AWS VPC resource map: six subnets, five route tables, Internet Gateway and NAT Gateway](screenshots/vpc-resource-map.png)

### CloudWatch dashboard

![CloudWatch dashboard: ALB, EC2 and RDS metrics](screenshots/cloudwatch-dashboard.jpg)

The dashboard provides request counts, target HTTP 5xx errors, healthy and unhealthy targets, ASG CPU utilization, RDS CPU utilization and database connections.

### Terraform reconciliation

![Terraform plan: no changes](screenshots/terraform-no-changes.jpg)

The final plan returned:

```text
No changes. Your infrastructure matches the configuration.
```

This confirms that the Terraform configuration and AWS infrastructure matched at verification time.

## 5. Infrastructure as Code and repository

Terraform configuration is deliberately kept at the repository root so all resources share a single root module and remote state.

| Files | Purpose |
|---|---|
| `providers.tf`, `variables.tf`, `lab-options.tf` | Provider, account guard and lab configuration |
| `backend.tf`, `.terraform.lock.hcl` | Remote state backend and provider version lock |
| `vpc.tf` | Networking, routing and subnets |
| `web.tf` | NAT, IAM, security groups, ALB, EC2 launch template and ASG |
| `database.tf` | RDS and database connectivity permissions |
| `edge.tf` | CloudFront and WAF |
| `monitoring.tf`, `dashboard.tf` | Alarms, SNS and monitoring dashboard |
| `outputs.tf` | Infrastructure outputs |
| `app.py`, `user-data.sh.tftpl` | Application and instance bootstrap |
| `.github/workflows/terraform.yml` | Automated source validation |
| [screenshots/](screenshots/) | Deployment evidence |
| [architecture/](architecture/) | Architecture documentation |
| `deployed-architecture.png` | Architecture diagram (PNG) |
| `deployed-network.png` | Initial network deployment evidence |

### Continuous integration

The [Terraform validation workflow](https://github.com/AIB-DevSecOps/aws-saa-scalable-webapp/actions/workflows/terraform.yml) runs on pushes and pull requests. It checks Terraform formatting, initializes providers without the AWS backend, validates the Terraform configuration, and checks Python syntax. It does not deploy infrastructure and does not require AWS credentials.

The [verified CI run #8](https://github.com/AIB-DevSecOps/aws-saa-scalable-webapp/actions/runs/52549378549) succeeded on 29 December 2026.

## 6. Reproducing the deployment

Use a dedicated authorized AWS sandbox. Terraform 1.17.3 and AWS provider 6.75.0 were used for this deployment. The provider lock file is committed.

```bash
git clone https://github.com/AIB-DevSecOps/aws-saa-scalable-webapp.git
cd aws-saa-scalable-webapp
export AWS_REGION=eu-north-1
export AWS_DEFAULT_REGION=eu-north-1
read -rp "Authorized AWS account ID: " TF_VAR_expected_account_id
export TF_VAR_expected_account_id
aws sts get-caller-identity
```

Authenticate using short-lived AWS credentials before deployment.

Bootstrap a dedicated S3 state bucket separately with public access blocked, encryption and versioning enabled. Create a private, ignored `backend.hcl`:

```hcl
bucket       = "YOUR-DEDICATED-STATE-BUCKET"
key          = "lab/terraform.tfstate"
region       = "eu-north-1"
encrypt      = true
use_lockfile = true
allowed_account_ids = ["YOUR-AUTHORIZED-12-DIGIT-ACCOUNT-ID"]
```

For the deployed lab, use the following local, ignored `lab.auto.tfvars`:

```hcl
enable_database   = true
enable_edge       = true
nat_per_az        = false
rds_multi_az      = true
db_instance_class = "db.t4g.micro"
```

```bash
terraform init -backend-config=backend.hcl
terraform fmt -check -recursive
terraform validate
terraform plan -out=lab.tfplan
# Review the plan, target account and expected costs before applying.
terraform apply lab.tfplan
terraform output
```

For an existing deployment, always reconnect to the correct existing remote state; never apply with an empty state. An existing local state must be migrated carefully, with a private backup, rather than creating duplicate resources.

Never commit Terraform state, plan files, the backend configuration, private variable files or AWS credentials.

## 7. Operational lessons learned

- **Remote state migration:** An intermediary proxy caused S3 signature validation errors for Terraform. Switching to AWS CloudShell resolved access, and the same infrastructure state was recovered with no resource recreation.
- **Auto Scaling initialization:** The new service-linked Auto Scaling role initially caused an access-denied error. After AWS retried successfully, target health and instance status were verified before removing the Terraform taint marker and completing deployment.
- **Database rollout:** The database endpoint initially returned HTTP 503 during the rolling update. Both instances subsequently ran launch template version 2 and the database check returned HTTP 200.
- **Infrastructure reconciliation:** The final Terraform plan showed no drift. GitHub Actions validated the source code successfully.

## 8. Production improvements and limitations

This is a functioning educational lab, not a fully hardened production system.

- **Resilience:** Use one NAT Gateway per AZ to eliminate the shared AZ egress dependency. RDS Multi-AZ is enabled, but controlled database failover and load-triggered ASG scale-out/scale-in have not been tested.
- **DNS and TLS:** Route 53 records, an owned domain, ACM and end-to-end TLS are not deployed. CloudFront uses its default HTTPS certificate; the ALB origin currently uses HTTP and is directly reachable.
- **Security:** Restrict origin access, use a dedicated least-privilege application database user instead of the managed master credential, and avoid exposing internal hostnames in a production application. The default network ACL remains in use. WAF common rules are a baseline; comprehensive OWASP testing is not claimed.
- **Monitoring:** SNS email delivery, an interactive Session Manager session, and measured CloudFront cache hits remain to be tested. Both SSM agents are confirmed Online.
- **Data protection:** Lab teardown skips the final RDS snapshot; production environments need a deliberate backup, recovery and retention policy.

## 9. Cost management and cleanup

NAT Gateway, public IPv4 addresses, ALB, EC2, EBS, RDS Multi-AZ, CloudFront, WAF, Secrets Manager and monitoring may incur charges. Check AWS Billing and credits. The live demo may be taken offline after assessment to control costs.

After evaluation, review a destruction plan for the authorized lab account and existing remote state before applying it. Do not delete the state bucket before all managed infrastructure has been removed. Review retained snapshots, Elastic IPs and S3 storage afterwards.

## References

- [AWS Well-Architected Framework](https://docs.aws.amazon.com/wellarchitected/latest/framework/welcome.html)
- [Amazon VPC](https://docs.aws.amazon.com/vpc/latest/userguide/)
- [Elastic Load Balancing](https://docs.aws.amazon.com/elasticloadbalancing/)
- [Amazon EC2 Auto Scaling](https://docs.aws.amazon.com/autoscaling/ec2/userguide/)
- [Amazon RDS](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/)
- [Amazon CloudFront](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/)
- [Terraform S3 backend](https://developer.hashicorp.com/terraform/language/backend/s3)
