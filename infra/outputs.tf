output "ecr_repository_url" {
  description = "Push the arm64 image here (tag it with a unique tag, e.g. the git SHA)."
  value       = aws_ecr_repository.app.repository_url
}

output "rds_endpoint" {
  description = "RDS endpoint (DB_HOST)."
  value       = aws_db_instance.main.address
}

output "rds_master_secret_arn" {
  description = "Secrets Manager secret holding the RDS master user/password (managed by RDS)."
  value       = aws_db_instance.main.master_user_secret[0].secret_arn
}

output "rails_master_key_secret_name" {
  description = "Set its value with `aws secretsmanager put-secret-value` (see secrets.tf)."
  value       = aws_secretsmanager_secret.rails_master_key.name
}

output "app_host" {
  description = "Public host name (APP_HOST). Use https://<app_host> as the LINE mini app endpoint URL."
  value       = local.app_host
}

output "name_servers" {
  description = "Name servers of the hosted zone created here. Ask the parent domain's DNS owner to add them as NS records for root_domain."
  value       = var.create_hosted_zone ? aws_route53_zone.root[0].name_servers : null
}

output "alb_dns_name" {
  description = "ALB DNS name (stage 2). Opening it directly returns 403 because of APP_HOST."
  value       = var.enable_app ? aws_lb.app[0].dns_name : null
}

output "ecs_cluster_name" {
  value = aws_ecs_cluster.main.name
}
