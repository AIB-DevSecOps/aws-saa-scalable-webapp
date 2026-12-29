# Deployment verification — AIB
Date: 29 December 2026. Evidence below summarizes the operator's actual terminal outputs. Account IDs, resource IDs, secret ARNs and state contents are intentionally omitted.

| Milestone | Observed outcome |
|---|---|
| Remote state | S3 object existed, version ID and AES256 present; CloudShell recovered all 19 existing managed network resources; no-change plan |
| Web tier | Initial plan: 22 additions; ASG role briefly failed then self-recovered; two targets healthy, HTTP 200 |
| Terraform recovery | ASG confirmed functional, untainted; scaling policy apply: 1 added, 0 changed, 0 destroyed; subsequent plan no changes |
| Database / AIB branding | Apply: 7 added, 4 changed, 2 destroyed (planned ALB + listener replacements). RDS creation 13m44s; available, MultiAZ true, public false |
| Launch template refresh | Two t3.micro instances in separate AZs, both version 2, InService and Healthy |
| Application DB test | HTTP 200, JSON database connected, query SELECT 1 |
| Edge deployment | Apply: 3 added, 0 changed, 0 destroyed; CloudFront status Deployed; WAF common managed rule attached to renamed ALB |
| HTTPS verification | /health returned healthy; /db returned database connected, query SELECT 1 |

## Verified application URL

https://db239qxqxsv3e.cloudfront.net

```text
GET /health
{"status":"healthy"}

GET /db
{"database": "connected", "query": "SELECT 1"}
```

## Remaining operational evidence

Record actual outputs, do not publish secrets or entire state.

- [ ] Final Terraform no-change plan after edge and optional dashboard deployment.
- [ ] CloudWatch dashboard exists and shows metrics.
- [ ] Confirm SNS subscription and benign notification test if configured.
- [ ] SSM managed instance online and Session Manager connection.
- [ ] Cache HIT on /static/style.css.
- [ ] Optional controlled scaling and RDS failover tests; record latency/availability.
- [ ] GitHub Actions validation succeeded.

Route 53/custom domain is not deployed. A one-NAT lab is deliberately used to reduce cost. WAF attachment is confirmed, but security coverage/failover behavior have not been independently tested.
