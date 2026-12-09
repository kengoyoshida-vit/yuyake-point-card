resource "aws_db_subnet_group" "main" {
  name       = "${local.name}-db"
  subnet_ids = local.private_subnet_ids

  tags = { Name = "${local.name}-db" }
}

# The Rails app uses 4 databases (primary, cache, queue, cable). They are created
# by `db:prepare` (bin/docker-entrypoint) at container start, so no db_name here.
# The master user can create databases.
resource "aws_db_instance" "main" {
  identifier = "${local.name}-db"

  engine         = "postgres"
  engine_version = var.db_engine_version
  instance_class = var.db_instance_class

  allocated_storage = var.db_allocated_storage
  storage_type      = "gp3"
  storage_encrypted = true

  username = local.db_username
  # RDS stores the master password in Secrets Manager (JSON with "username" and
  # "password"), so it never appears in the Terraform state or code.
  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.db.id]
  publicly_accessible    = false
  multi_az               = false

  backup_retention_period = var.db_backup_retention_days
  # UTC. 18:00-19:00 UTC = 03:00-04:00 JST.
  backup_window = "18:00-19:00"
  # UTC. Sunday 19:00 UTC = Monday 04:00 JST (away from the Friday event).
  maintenance_window         = "sun:19:00-sun:20:00"
  auto_minor_version_upgrade = true
  copy_tags_to_snapshot      = true

  deletion_protection       = var.deletion_protection
  skip_final_snapshot       = false
  final_snapshot_identifier = "${local.name}-db-final"

  # Minor versions are upgraded by AWS; do not fight it.
  lifecycle {
    ignore_changes = [engine_version]
  }

  tags = { Name = "${local.name}-db" }
}
