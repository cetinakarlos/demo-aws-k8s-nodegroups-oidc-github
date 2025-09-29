terraform {
  required_providers {
    aws = { source = "hashicorp/aws", version = ">= 5.0" }
  }
}

# Cert en us-east-1 para CloudFront
resource "aws_acm_certificate" "this" {
  domain_name               = var.domain_name
  subject_alternative_names = var.alternative_names
  validation_method         = "DNS"
  lifecycle {
    create_before_destroy = true
  }
  provider = aws.us_east_1
}

# Records de validación en Route53
resource "aws_route53_record" "validation" {
  for_each = {
    for dvo in aws_acm_certificate.this.domain_validation_options : dvo.domain_name => {
      name  = dvo.resource_record_name
      type  = dvo.resource_record_type
      value = dvo.resource_record_value
    }
  }
  zone_id = var.hosted_zone_id
  name    = each.value.name
  type    = each.value.type
  ttl     = 60
  records = [each.value.value]
}

resource "aws_acm_certificate_validation" "this" {
  certificate_arn         = aws_acm_certificate.this.arn
  validation_record_fqdns = [for r in aws_route53_record.validation : r.fqdn]
  provider                = aws.us_east_1
}

# CloudFront con el ALB como origen
resource "aws_cloudfront_distribution" "this" {
  enabled             = true
  comment             = "CDN for ${var.domain_name}"
  default_root_object = ""

  aliases = concat([var.domain_name], var.alternative_names)

  origin {
    domain_name = var.origin_domain_name
    origin_id   = "alb-origin"

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = var.origin_protocol_policy
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }

  default_cache_behavior {
    allowed_methods        = ["GET","HEAD","OPTIONS","PUT","PATCH","POST","DELETE"]
    cached_methods         = ["GET","HEAD","OPTIONS"]
    target_origin_id       = "alb-origin"
    viewer_protocol_policy = "redirect-to-https"

    forwarded_values {
      query_string = true
      headers      = ["*"]
      cookies { forward = "all" }
    }

    min_ttl     = var.min_ttl
    default_ttl = var.default_ttl
    max_ttl     = var.max_ttl
    compress    = true
  }

  restrictions {
    geo_restriction { restriction_type = "none" }
  }

  viewer_certificate {
    acm_certificate_arn      = aws_acm_certificate_validation.this.certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }

  price_class = var.price_class

  dynamic "logging_config" {
    for_each = var.enable_logging && var.log_bucket != null ? [1] : []
    content {
      bucket = "${var.log_bucket}.s3.amazonaws.com"
      prefix = "cloudfront/${var.domain_name}/"
      include_cookies = true
    }
  }

  depends_on = [aws_acm_certificate_validation.this]
}

# Alias en Route53 a la distribución (A apex o subdominio)
resource "aws_route53_record" "alias" {
  zone_id = var.hosted_zone_id
  name    = var.domain_name
  type    = "A"
  alias {
    name                   = aws_cloudfront_distribution.this.domain_name
    zone_id                = aws_cloudfront_distribution.this.hosted_zone_id
    evaluate_target_health = false
  }
}
