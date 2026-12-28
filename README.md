# Network Terraform module

This directory contains the deployed network foundation. The actual first
deployment used Terraform 1.17.3 and AWS provider 6.75.0. The account guard
requires the ID of your own authorized account. The same six subnet CIDRs
are used in the lab; do not change the VPC CIDR without updating those CIDRs.

The state backend is local in this snapshot. The S3 migration is a planned
milestone. Do not initialize a fresh clone and apply on top of existing
resources; use the existing state or complete the state migration first.
The dependency lockfile records the provider version and checksums from the initial deployment.
