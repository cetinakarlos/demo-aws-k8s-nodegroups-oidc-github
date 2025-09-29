output "vpc_id" { value = module.vpc_this.vpc_id }
output "public_subnet_ids" { value = module.vpc_this.public_subnet_ids }
output "private_subnet_ids" { value = module.vpc_this.private_subnet_ids }
output "cluster_endpoint" { value = module.eks_cluster_this.cluster_endpoint }
output "oidc_provider_arn" { value = module.eks_cluster_this.oidc_provider_arn }
output "helm_bucket" { value = module.s3_helm_repo_this.bucket_name }
output "gha_role_arn" {
  value       = module.gha_oidc_role.role_arn
  description = "ARN del rol que asumirá GitHub Actions"
}
output "ecr_app_repo_url" {
  value       = module.ecr_this.app_repo_url
  description = "URI de ECR para la imagen (repo)"
}

output "node_role_arn" { value = module.iam_roles_ci_this.node_role_arn }
output "node_role_name" { value = module.iam_roles_ci_this.node_role_name }

output "cluster_name" {
  value       = local.cluster_name
  description = "Nombre del clúster EKS"
}

output "aws_region" {
  value       = var.aws_region
  description = "Región AWS"
}

output "cdn_domain_name"        { value = module.cdn_demo.distribution_domain_name }
output "cdn_alias_fqdn"         { value = module.cdn_demo.alias_fqdn }
output "cdn_certificate_arn"    { value = module.cdn_demo.certificate_arn }
