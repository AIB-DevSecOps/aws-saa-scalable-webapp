variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "eu-north-1"
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "manara-saa"
}

variable "vpc_cidr" {
  description = "VPC CIDR block (subnet CIDRs are defined in vpc.tf)"
  type        = string
  default     = "10.0.0.0/16"
}

variable "expected_account_id" {
  description = "Authorized personal AWS account ID"
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.expected_account_id))
    error_message = "The AWS account ID must contain 12 digits."
  }
}
