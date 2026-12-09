data "aws_rds_engine_version" "postgres" {
  engine             = "postgres"
  preferred_versions = ["18.7", "18.6", "18.5", "18.4", "18.3", "18.2", "18.1"]
}

resource "aws_db_subnet_group" "base" {
  name       = "${var.prefijo}-base"
  subnet_ids = aws_subnet.privada[*].id

  tags = {
    Nombre = "${var.prefijo}-base"
  }
}

resource "aws_db_parameter_group" "base" {
  name   = "${var.prefijo}-postgres"
  family = "postgres18"

  parameter {
    name         = "rds.force_ssl"
    value        = "1"
    apply_method = "pending-reboot"
  }
}

resource "aws_db_instance" "principal" {
  identifier = "${var.prefijo}-postgres"

  engine         = "postgres"
  engine_version = data.aws_rds_engine_version.postgres.version
  instance_class = var.clase_base

  db_name  = "kata"
  username = "kata_admin"

  manage_master_user_password = true

  allocated_storage = 20
  storage_type      = "gp3"
  storage_encrypted = true

  db_subnet_group_name   = aws_db_subnet_group.base.name
  parameter_group_name   = aws_db_parameter_group.base.name
  vpc_security_group_ids = [aws_security_group.base.id]
  publicly_accessible    = false
  multi_az               = false

  backup_retention_period = var.retencion_respaldos_dias
  copy_tags_to_snapshot   = true
  deletion_protection     = false
  skip_final_snapshot     = true

  auto_minor_version_upgrade = true
  apply_immediately          = true

  tags = {
    Nombre = "${var.prefijo}-postgres"
  }
}
