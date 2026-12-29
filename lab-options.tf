variable "enable_database" {
  description = "Deploy PostgreSQL RDS (billable)"
  type        = bool
  default     = false
}

variable "rds_multi_az" {
  description = "Use an RDS standby in a second AZ"
  type        = bool
  default     = true
}

variable "db_instance_class" {
  type    = string
  default = "db.t4g.micro"
}

variable "enable_edge" {
  description = "Deploy CloudFront and regional AWS WAF (billable)"
  type        = bool
  default     = false
}

variable "nat_per_az" {
  description = "Create one NAT gateway per AZ rather than one shared gateway"
  type        = bool
  default     = false
}

variable "alert_email" {
  description = "Optional SNS email recipient; confirm the subscription"
  type        = string
  default     = ""
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}
