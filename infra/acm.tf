# Stage 2 (enable_app = true). The Route 53 hosted zone for var.root_domain must
# exist and be reachable from the internet: either created by this configuration
# (create_hosted_zone = true, see dns.tf) and already delegated by the parent
# domain's DNS, or an existing zone in this account. Otherwise the certificate
# validation below never completes.

data "aws_route53_zone" "root" {
  count = var.enable_app && !var.create_hosted_zone ? 1 : 0

  name         = var.root_domain
  private_zone = false
}

resource "aws_acm_certificate" "app" {
  count = local.app_count

  domain_name       = local.app_host
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_route53_record" "cert_validation" {
  for_each = var.enable_app ? {
    for dvo in aws_acm_certificate.app[0].domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      type   = dvo.resource_record_type
      record = dvo.resource_record_value
    }
  } : {}

  zone_id         = local.route53_zone_id
  name            = each.value.name
  type            = each.value.type
  records         = [each.value.record]
  ttl             = 60
  allow_overwrite = true
}

resource "aws_acm_certificate_validation" "app" {
  count = local.app_count

  certificate_arn         = aws_acm_certificate.app[0].arn
  validation_record_fqdns = [for r in aws_route53_record.cert_validation : r.fqdn]
}
