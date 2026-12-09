resource "aws_cloudwatch_log_group" "app" {
  name              = "/ecs/${local.name}"
  retention_in_days = var.log_retention_days
}

resource "aws_ecs_cluster" "main" {
  name = local.name
}

# --- Stage 2 (enable_app = true) ---

resource "aws_ecs_task_definition" "app" {
  count = local.app_count

  family                   = local.name
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.task_cpu
  memory                   = var.task_memory
  execution_role_arn       = aws_iam_role.task_execution.arn
  task_role_arn            = aws_iam_role.task.arn

  # The image must be built for arm64.
  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "ARM64"
  }

  container_definitions = jsonencode([{
    name      = "app"
    image     = "${aws_ecr_repository.app.repository_url}:${var.image_tag}"
    essential = true

    # Thruster listens on HTTP_PORT (set to 8080 in the Dockerfile).
    portMappings = [{ containerPort = 8080, protocol = "tcp" }]

    environment = [
      { name = "DB_HOST", value = aws_db_instance.main.address },
      { name = "DB_PORT", value = tostring(aws_db_instance.main.port) },
      { name = "DB_USERNAME", value = local.db_username },
      { name = "APP_HOST", value = local.app_host },
      { name = "SOLID_QUEUE_IN_PUMA", value = "true" },
    ]

    secrets = [
      {
        name      = "RAILS_MASTER_KEY"
        valueFrom = aws_secretsmanager_secret.rails_master_key.arn
      },
      {
        # The RDS-managed secret is JSON; pick the "password" key.
        name      = "YUYAKE_APP_DATABASE_PASSWORD"
        valueFrom = "${aws_db_instance.main.master_user_secret[0].secret_arn}:password::"
      },
    ]

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = aws_cloudwatch_log_group.app.name
        "awslogs-region"        = var.aws_region
        "awslogs-stream-prefix" = "app"
      }
    }
  }])

  lifecycle {
    precondition {
      condition     = var.image_tag != ""
      error_message = "Set image_tag (a tag that exists in ECR) when enable_app = true."
    }
  }
}

resource "aws_ecs_service" "app" {
  count = local.app_count

  name            = local.name
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.app[0].arn
  desired_count   = var.desired_count
  launch_type     = "FARGATE"

  # A rolling deploy briefly runs a second task next to the current one.
  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200

  # Roll back automatically when new tasks cannot become healthy
  # (e.g. a failing migration in db:prepare).
  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  # Rails needs a few seconds to boot, and db:prepare runs first.
  health_check_grace_period_seconds = 180

  # `aws ecs execute-command` for rails console / first admin user.
  enable_execute_command = true

  network_configuration {
    subnets          = local.public_subnet_ids
    security_groups  = [aws_security_group.app.id]
    assign_public_ip = true
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.app[0].arn
    container_name   = "app"
    container_port   = 8080
  }

  depends_on = [aws_lb_listener.https]
}
