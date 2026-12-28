# Scalable Web Application on AWS

**AWS Solutions Architect – Associate | Manara Graduation Project | Project 1**

**Author:** Anas Iben Ayad  
**Region:** Stockholm (`eu-north-1`)  
**Status:** Work in progress — network foundation deployed and verified.

## Overview

This project designs a highly available, secure and scalable web application
on AWS. Infrastructure is provisioned with Terraform and maintained using
version-controlled Infrastructure as Code. The application tier is designed
to run on EC2 instances behind an Application Load Balancer (ALB), with
an Auto Scaling Group and an isolated PostgreSQL Multi-AZ database.

The project is being implemented incrementally. This initial submission
contains the actual, deployed network foundation, the target architecture
and a roadmap for the remaining components. The illustrations explicitly
distinguish the existing resources from the planned services.

## Solution architecture (target)

![Target AWS architecture](architecture/target-architecture.png)

**Target design, not yet deployed:** traffic reaches the application using
Route 53, CloudFront and a public ALB across two Availability Zones. AWS WAF
protects the ALB. The ALB forwards requests to EC2 targets in private
application subnets. An Auto Scaling Group maintains capacity and adjusts
it as demand changes. The database is isolated from inbound Internet access;
RDS Multi-AZ provides a primary and a standby for failover, not a read replica.
NAT gateways provide outbound connectivity for the private application tier.
SSM provides instance administration without public SSH. CloudWatch and SNS
provide monitoring and alerting. A private, versioned S3 backend with native
state locking is planned for Terraform state storage.

The resilient target uses one NAT gateway per Availability Zone. For short
lab tests, a single NAT gateway may be used to reduce cost; this introduces
an AZ dependency and is not equivalent to the production-grade design.
Route 53 and TLS configuration will depend on availability of a domain and
certificate. The design routes the primary user domain through CloudFront,
with the ALB as its origin.

## Current implementation

![Deployed AWS network architecture](architecture/deployed-network.png)

The initial Terraform deployment completed successfully on 17 December 2026,
creating **19 Terraform-managed resources** with no changes or deletions.
The AWS console resource map confirmed the expected network topology.

| Resource | Quantity | Status |
| --- | ---: | --- |
| VPC | 1 | Deployed |
| Public subnets | 2 | Deployed |
| Private application subnets | 2 | Deployed |
| Private database subnets | 2 | Deployed |
| Internet Gateway | 1 | Deployed |
| Custom route tables | 4 | Deployed |
| Internet default route | 1 | Deployed |
| Subnet route table associations | 6 | Deployed |
| **Terraform-managed total** | **19** | **Verified** |

The AWS-created main route table is additional to the four custom route
tables. It is not counted as a Terraform-managed resource here.

### Network addressing

| Tier | AZ A (`eu-north-1a`) | AZ B (`eu-north-1b`) | Routing |
| --- | --- | --- | --- |
| Public | `10.0.1.0/24` | `10.0.2.0/24` | Internet Gateway |
| Application | `10.0.11.0/24` | `10.0.12.0/24` | Local only for now; NAT planned |
| Database | `10.0.21.0/24` | `10.0.22.0/24` | Local only |

VPC CIDR: `10.0.0.0/16`. DNS support and DNS hostnames are enabled. All
subnets disable automatic public IP assignment. Public subnets are defined
by their route to the Internet Gateway, not by an automatically assigned IP.
No NAT gateway or public-facing application is currently deployed.

## Repository structure

```text
.
├── README.md
├── .gitignore
├── architecture/
│   ├── deployed-network.png
│   └── target-architecture.png
├── evidence/
│   └── network-deployment.md
└── terraform/
    ├── README.md
    ├── .terraform.lock.hcl
    ├── providers.tf
    ├── variables.tf
    ├── vpc.tf
    └── outputs.tf
```

## How to reproduce the network foundation

Prerequisites: an authorized AWS account with permissions to manage the
network resources, Terraform >= 1.10 and < 2.0, AWS CLI and Git.
Use a dedicated sandbox or personal account. Prefer temporary credentials.

```bash
cd terraform
# Set the name of your own configured AWS CLI profile.
export AWS_PROFILE=your-lab-profile
aws sts get-caller-identity

# Enter your independently verified authorized AWS account ID.
read -rp "AWS Account ID: " TF_VAR_expected_account_id
export TF_VAR_expected_account_id
export AWS_EC2_METADATA_DISABLED=true

terraform init
terraform fmt -check -recursive
terraform validate
terraform plan -out=tfplan
# Review the plan before applying!
terraform apply tfplan
terraform output
terraform state list
```

A fresh, empty state should plan 19 additions. The code contains an account
allow-list guard to reduce accidental deployments to the wrong account.
The existing deployment already has a state file; do not apply this
repository with a new empty state against that deployment.

Only the network foundation is implemented. Do not expect a live application
URL until the application and load balancing milestones are complete.

### Validation performed

- [x] Terraform initialization and AWS provider installation.
- [x] Terraform formatting and configuration validation.
- [x] Plan generated: 19 additions, zero changes and zero deletions.
- [x] Successful apply: 19 additions.
- [x] AWS VPC console resource map inspected.
- [ ] Application endpoint, scaling, failover and security tests (future work).

See [sanitized deployment evidence](evidence/network-deployment.md).

## Security, reliability and operational design

- Network isolation: public load-balancing tier, private compute tier and
  private database tier.
- Security Groups: planned least-privilege access from ALB to application
  and application to PostgreSQL; no public database or SSH ingress.
- IAM: temporary credentials for human operators and scoped instance roles.
- Availability: multi-AZ application placement and RDS Multi-AZ failover
  are design objectives; they will be tested after implementation.
- Observability: planned CloudWatch logs, metrics and alarms with SNS.
- IaC: plan review before apply, explicit expected account ID, private
  Terraform State, and eventually a CI/CD workflow using short-lived OIDC.
- Cost: deploy chargeable components only for testing, monitor credits and
  budgets, and tear down test resources when no longer needed. NAT gateways,
  EC2, ALB, RDS and other services may be billable.

## Implementation roadmap

| Milestone | Status |
| --- | --- |
| AWS CLI, Terraform and Git setup | Complete |
| VPC, IGW, route tables and six subnets | Complete |
| Private S3 Terraform backend, versioning and native locking | Planned / next |
| Security Groups and IAM instance role with SSM | Planned |
| NAT egress and EC2 Launch Template | Planned |
| ALB, target group and ASG across two AZs | Planned |
| Sample application with PostgreSQL RDS Multi-AZ | Planned |
| CloudFront, WAF, Route 53 and TLS | Planned |
| CloudWatch, SNS and resiliency tests | Planned |
| GitHub Actions, demonstration and final documentation | Planned |

## Cleanup

Review the infrastructure and confirm the account before running
`terraform plan -destroy`. Use the correct Terraform state and review the
destroy plan before applying it. Do not delete the state backend before
managed resources have been removed. Check AWS Billing afterwards.

## References

- [AWS Well-Architected Framework](https://docs.aws.amazon.com/wellarchitected/latest/framework/welcome.html)
- [Amazon VPC documentation](https://docs.aws.amazon.com/vpc/)
- [Elastic Load Balancing](https://docs.aws.amazon.com/elasticloadbalancing/)
- [Amazon EC2 Auto Scaling](https://docs.aws.amazon.com/autoscaling/ec2/userguide/)
- [Amazon RDS Multi-AZ deployments](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/Concepts.MultiAZ.html)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [Terraform S3 backend](https://developer.hashicorp.com/terraform/language/backend/s3)
