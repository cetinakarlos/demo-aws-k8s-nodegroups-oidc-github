output "role_arn" {
  description = "ARN del rol asumible por GitHub Actions (OIDC)"
  value       = aws_iam_role.gha_deployer.arn
}

output "oidc_provider_arn" {
  description = "ARN del OIDC provider de GitHub usado por el rol"
  value       = local.oidc_provider_arn
}

output "policy_arn" {
  description = "ARN de la policy adjunta al rol"
  value       = aws_iam_policy.gha_policy.arn
}




