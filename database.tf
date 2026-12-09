data "aws_rds_engine_version" "postgres" {
  engine             = "postgres"
  preferred_versions = ["18.7", "18.6", "18.5", "18.4", "18.3", "18.2", "18.1"]
}

resource "aws_db_subnet_group" "database" {
  name       = "${var.prefix}-base"
  subnet_ids = aws_subnet.private[*].id

  tags = {
    Nombre = "${var.prefix}-base"
  }
}

resource "aws_db_parameter_group" "database" {
  name   = "${var.prefix}-postgres"
  family = "postgres18"

  parameter {
    name         = "rds.force_ssl"
    value        = "1"
    apply_method = "pending-reboot"
  }
}

resource "aws_db_instance" "main" {
  identifier = "${var.prefix}-postgres"

  engine         = "postgres"
  engine_version = data.aws_rds_engine_version.postgres.version
  instance_class = var.db_instance_class

  db_name  = "kata"
  username = "kata_admin"

  manage_master_user_password = true

  allocated_storage = 20
  storage_type      = "gp3"
  storage_encrypted = true

  db_subnet_group_name   = aws_db_subnet_group.database.name
  parameter_group_name   = aws_db_parameter_group.database.name
  vpc_security_group_ids = [aws_security_group.database.id]
  publicly_accessible    = false
  multi_az               = false

  backup_retention_period = var.backup_retention_days
  copy_tags_to_snapshot   = true
  deletion_protection     = false
  skip_final_snapshot     = true

  auto_minor_version_upgrade = true
  apply_immediately          = true

  tags = {
    Nombre = "${var.prefix}-postgres"
  }
}
