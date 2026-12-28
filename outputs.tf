output "vpc_id" {
  description = "ID of the project VPC"
  value       = aws_vpc.main.id
}

output "availability_zones" {
  description = "Selected Availability Zones"
  value       = local.azs
}

output "subnet_ids" {
  description = "IDs of all project subnets"
  value = {
    for name, subnet in aws_subnet.main :
    name => subnet.id
  }
}

output "internet_gateway_id" {
  description = "Internet Gateway ID"
  value       = aws_internet_gateway.main.id
}
