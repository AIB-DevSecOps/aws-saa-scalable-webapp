data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs = slice(sort(
    data.aws_availability_zones.available.names
  ), 0, 2)

  subnets = {
    public-a = {
      az    = 0
      cidr  = "10.0.1.0/24"
      route = "public"
    }
    public-b = {
      az    = 1
      cidr  = "10.0.2.0/24"
      route = "public"
    }
    app-a = {
      az    = 0
      cidr  = "10.0.11.0/24"
      route = "app-a"
    }
    app-b = {
      az    = 1
      cidr  = "10.0.12.0/24"
      route = "app-b"
    }
    db-a = {
      az    = 0
      cidr  = "10.0.21.0/24"
      route = "database"
    }
    db-b = {
      az    = 1
      cidr  = "10.0.22.0/24"
      route = "database"
    }
  }
}

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}

resource "aws_subnet" "main" {
  for_each = local.subnets

  vpc_id                  = aws_vpc.main.id
  cidr_block              = each.value.cidr
  availability_zone       = local.azs[each.value.az]
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.project_name}-${each.key}"
    Tier = each.value.route
  }
}

resource "aws_route_table" "main" {
  for_each = toset([
    "public",
    "app-a",
    "app-b",
    "database"
  ])

  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-rt-${each.key}"
  }
}

resource "aws_route" "public" {
  route_table_id         = aws_route_table.main["public"].id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.main.id
}

resource "aws_route_table_association" "main" {
  for_each = local.subnets

  subnet_id      = aws_subnet.main[each.key].id
  route_table_id = aws_route_table.main[each.value.route].id
}
