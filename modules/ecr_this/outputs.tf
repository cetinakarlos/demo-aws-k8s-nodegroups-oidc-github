output "app_repo_name" {
  value = aws_ecr_repository.app.name
}

output "app_repo_arn" {
  value = aws_ecr_repository.app.arn
}

output "app_repo_url" {
  value = aws_ecr_repository.app.repository_url
}

output "charts_repo_name" {
  value       = try(aws_ecr_repository.charts[0].name, null)
  description = "Null si create_charts_repo=false"
}

output "charts_repo_arn" {
  value       = try(aws_ecr_repository.charts[0].arn, null)
  description = "Null si create_charts_repo=false"
}

output "charts_repo_url" {
  value       = try(aws_ecr_repository.charts[0].repository_url, null)
  description = "Null si create_charts_repo=false"
}
