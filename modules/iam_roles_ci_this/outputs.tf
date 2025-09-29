# Rol de NODOS EKS
output "node_role_arn" {
  description = "ARN del IAM Role usado por el EKS Node Group"
  value       = aws_iam_role.eks_node.arn
}

output "node_role_name" {
  description = "Nombre del IAM Role de nodos"
  value       = aws_iam_role.eks_node.name
}

# (Opcional) Si quieres exponer también los roles de CodeBuild/CodeDeploy:
output "codebuild_role_arn" {
  value       = aws_iam_role.codebuild.arn
  description = "ARN del rol de CodeBuild"
}

output "codedeploy_role_arn" {
  value       = aws_iam_role.codedeploy.arn
  description = "ARN del rol de CodeDeploy"
}
