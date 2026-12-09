locals {
  name = var.project

  # Public host name of the app. Must match APP_HOST, the DNS record and the
  # LINE mini app endpoint URL. One shared host for all events (tenants are told
  # apart by path in the app, not by host name).
  app_host = var.app_subdomain == "" ? var.root_domain : "${var.app_subdomain}.${var.root_domain}"

  # Hosted zone used for the app record and the ACM validation records (stage 2).
  route53_zone_id = var.enable_app ? (
    var.create_hosted_zone ? aws_route53_zone.root[0].zone_id : data.aws_route53_zone.root[0].zone_id
  ) : null

  # Stage 2 resources use this as their `count`.
  app_count = var.enable_app ? 1 : 0

  azs = slice(data.aws_availability_zones.available.names, 0, 2)

  # Network outputs consumed by the rest of the configuration. To use an
  # existing VPC instead, replace network.tf and point these locals at it.
  vpc_id             = aws_vpc.main.id
  public_subnet_ids  = aws_subnet.public[*].id
  private_subnet_ids = aws_subnet.private[*].id

  db_username = "yuyake_app"
}
