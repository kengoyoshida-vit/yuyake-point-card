# Stage 1 (create_hosted_zone = true): the hosted zone for root_domain.
# After the first apply, give the name_servers output to the owner of the parent
# domain's DNS and ask them to add NS records for root_domain (delegation).
# Stage 2 cannot finish (certificate validation) until the delegation is live.
resource "aws_route53_zone" "root" {
  count = var.create_hosted_zone ? 1 : 0

  name = var.root_domain
}

# Stage 2 (enable_app = true): point the app host at the ALB.
resource "aws_route53_record" "app" {
  count = local.app_count

  zone_id = local.route53_zone_id
  name    = local.app_host
  type    = "A"

  alias {
    name                   = aws_lb.app[0].dns_name
    zone_id                = aws_lb.app[0].zone_id
    evaluate_target_health = true
  }
}
