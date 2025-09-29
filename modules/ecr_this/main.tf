terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

locals {
  tags = merge(
    {
      Project = var.name_prefix
      Env     = var.env
      Managed = "terraform"
    },
    var.tags
  )
}

# Repo ECR para la imagen de la app
resource "aws_ecr_repository" "app" {
  name                 = "${var.name_prefix}/${var.app_repo_name}"
  image_tag_mutability = var.immutable ? "IMMUTABLE" : "MUTABLE"

  image_scanning_configuration {
    scan_on_push = var.scan_on_push
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = local.tags

  lifecycle {
    ignore_changes = [image_tag_mutability] # evita drift si se cambia manualmente
  }
}

# Política de ciclo de vida: conserva las N últimas tags, borra lo viejo
resource "aws_ecr_lifecycle_policy" "app" {
  repository = aws_ecr_repository.app.name
  policy     = jsonencode({
    rules = [
      {
        rulePriority = 1,
        description  = "Keep recent image tags",
        selection    = {
          tagStatus     = "tagged",
          tagPrefixList = ["v", "release", "prod", "stg", "dev"],
          countType     = "imageCountMoreThan",
          countNumber   = var.keep_last
        },
        action = { type = "expire" }
      },
      {
        rulePriority = 2,
        description  = "Expire untagged older than X days",
        selection    = {
          tagStatus = "untagged",
          countType = "sinceImagePushed",
          countUnit = "days",
          countNumber = var.untagged_max_age_days
        },
        action = { type = "expire" }
      }
    ]
  })
}

# Repo ECR opcional para Helm charts (OCI)
resource "aws_ecr_repository" "charts" {
  count                = var.create_charts_repo ? 1 : 0
  name                 = "${var.name_prefix}/${var.charts_repo_name}"
  image_tag_mutability = "IMMUTABLE"

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"
  }

  tags = local.tags
}

resource "aws_ecr_lifecycle_policy" "charts" {
  count      = var.create_charts_repo ? 1 : 0
  repository = aws_ecr_repository.charts[0].name
  policy     = jsonencode({
    rules = [
      {
        rulePriority = 1,
        description  = "Keep tagged chart versions by prefix",
        selection    = {
          tagStatus     = "tagged",
          tagPrefixList = var.chart_tag_prefixes,
          countType     = "imageCountMoreThan",
          countNumber   = var.keep_last_charts
        },
        action = { type = "expire" }
      }
    ]
  })
}
