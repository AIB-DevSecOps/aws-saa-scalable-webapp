resource "aws_security_group" "db" {
  count       = var.enable_database ? 1 : 0
  name_prefix = "${var.project_name}-db-"
  vpc_id      = aws_vpc.main.id
  description = "Private PostgreSQL; application access only"
}

resource "aws_vpc_security_group_ingress_rule" "db_from_app" {
  count                        = var.enable_database ? 1 : 0
  security_group_id            = aws_security_group.db[0].id
  referenced_security_group_id = aws_security_group.app.id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}

resource "aws_db_subnet_group" "main" {
  count      = var.enable_database ? 1 : 0
  name       = "${var.project_name}-db-subnets"
  subnet_ids = [aws_subnet.main["db-a"].id, aws_subnet.main["db-b"].id]
}

resource "aws_db_instance" "main" {
  count                       = var.enable_database ? 1 : 0
  identifier                  = "${var.project_name}-postgres"
  engine                      = "postgres"
  instance_class              = var.db_instance_class
  allocated_storage           = 20
  storage_type                = "gp3"
  storage_encrypted           = true
  db_name                     = "manara"
  username                    = "labadmin"
  manage_master_user_password = true
  multi_az                    = var.rds_multi_az
  publicly_accessible         = false
  db_subnet_group_name        = aws_db_subnet_group.main[0].name
  vpc_security_group_ids      = [aws_security_group.db[0].id]
  backup_retention_period     = 1
  deletion_protection         = false
  skip_final_snapshot         = true
  delete_automated_backups    = true
  # Short-lived training database; never use these deletion settings in production.
}

resource "aws_iam_role_policy" "db_secret" {
  count = var.enable_database ? 1 : 0
  name  = "ReadLabDatabaseSecret"
  role  = aws_iam_role.ec2.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["secretsmanager:GetSecretValue"]
      Resource = aws_db_instance.main[0].master_user_secret[0].secret_arn
    }]
  })
}

output "database_endpoint" {
  value = var.enable_database ? aws_db_instance.main[0].endpoint : null
}
