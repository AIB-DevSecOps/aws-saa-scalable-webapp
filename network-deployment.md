# Network deployment evidence

The following short, sanitized excerpts are from the actual deployment
terminal log on 17 December 2026. Account IDs, workstation names, resource IDs
and authentication details are deliberately omitted.

```text
Terraform has been successfully initialized!
- Installed hashicorp/aws v6.75.0 (signed by HashiCorp)

Success! The configuration is valid.

Plan: 19 to add, 0 to change, 0 to destroy.

Apply complete! Resources: 19 added, 0 changed, 0 destroyed.
```

The recorded outputs show Availability Zones `eu-north-1a` and `eu-north-1b`,
six subnets, a VPC ID and an Internet Gateway ID. The AWS console VPC Resource
Map was also inspected and showed the expected six subnets, five route tables
(four custom tables plus the automatically created main route table), and the
Internet Gateway.

The network foundation is the only deployment milestone confirmed in this
initial submission. No EC2, ALB, ASG, RDS, CloudFront, WAF or monitoring
deployment is claimed here.
