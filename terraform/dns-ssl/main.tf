
resource "aws_route53_zone" "team11" {
  name = var.domain_name
}

resource "aws_route53_record" "team11_delegation" {
  zone_id = var.parent_zone_id
  name    = var.domain_name
  type    = "NS"
  ttl     = 300

  records = aws_route53_zone.team11.name_servers
}

resource "aws_acm_certificate" "wildcard" {
  domain_name       = "*.${var.domain_name}"
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}


resource "aws_route53_record" "acm_validation" {
  for_each = {
    for dvo in aws_acm_certificate.wildcard.domain_validation_options :
    dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  }

  zone_id         = aws_route53_zone.team11.zone_id
  name            = each.value.name
  type            = each.value.type
  records         = [each.value.record]
  ttl             = 60
  allow_overwrite = true
}

resource "aws_acm_certificate_validation" "wildcard" {
  certificate_arn = aws_acm_certificate.wildcard.arn

  validation_record_fqdns = [
    for record in aws_route53_record.acm_validation :
    record.fqdn
  ]

  depends_on = [
    aws_route53_record.team11_delegation
  ]
}

resource "aws_route53_record" "bankapp_alias" {
  count = var.bankapp_alb == null ? 0 : 1

  zone_id = aws_route53_zone.team11.zone_id
  name    = "app.${var.domain_name}"
  type    = "A"

  alias {
    name                   = var.bankapp_alb.dns_name
    zone_id                = var.bankapp_alb.canonical_hosted_zone_id
    evaluate_target_health = true
  }
}

resource "aws_route53_record" "sonarqube_alias" {
  count = var.sonarqube_alb == null ? 0 : 1

  zone_id = aws_route53_zone.team11.zone_id
  name    = "sonar.${var.domain_name}"
  type    = "A"

  alias {
    name                   = var.sonarqube_alb.dns_name
    zone_id                = var.sonarqube_alb.canonical_hosted_zone_id
    evaluate_target_health = true
  }
}