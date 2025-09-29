output "certificate_arn" {
  value       = aws_acm_certificate_validation.this.certificate_arn
  description = "ACM ARN (us-east-1) validado"
}

output "distribution_domain_name" {
  value       = aws_cloudfront_distribution.this.domain_name
  description = "DNS de CloudFront"
}

output "alias_fqdn" {
  value       = aws_route53_record.alias.fqdn
  description = "FQDN publicado en Route53"
}
