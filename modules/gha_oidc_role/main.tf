terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

#############################
# OIDC provider (GitHub)
#############################
# Crea el OIDC provider si no existe (puedes desactivar con create_oidc=false)
data "tls_certificate" "github" {
  url = "https://token.actions.githubusercontent.com"
}

resource "aws_iam_openid_connect_provider" "github" {
  count           = var.create_oidc ? 1 : 0
  url             = "https://token.actions.githubusercontent.com"
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.github.certificates[0].sha1_fingerprint]
}

# Usa el OIDC existente si no lo creas aquí
locals {
  oidc_provider_arn = var.create_oidc ? aws_iam_openid_connect_provider.github[0].arn : var.existing_oidc_provider_arn
}

#############################
# Trust policy (assume role)
#############################
# Limita por owner/repo y refs (branches/tags) usando sub claims.
data "aws_iam_policy_document" "gha_assume" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [local.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    # Permite varias refs (branches/tags). E.g., refs/heads/main, refs/tags/v*
    dynamic "condition" {
      for_each = length(var.allowed_subs) > 0 ? [1] : []
      content {
        test     = "StringLike"
        variable = "token.actions.githubusercontent.com:sub"
        values   = [for s in var.allowed_subs : "repo:${var.github_owner}/${var.github_repo}:${s}"]
      }
    }
  }
}

resource "aws_iam_role" "gha_deployer" {
  name               = var.role_name
  assume_role_policy = data.aws_iam_policy_document.gha_assume.json
  tags               = var.tags
}

data "aws_iam_policy_document" "gha_policy" {
  # Login a ECR
  statement {
    sid     = "EcrGetAuth"
    effect  = "Allow"
    actions = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  # Push/Pull a tus repos (app + charts)
  statement {
    sid     = "EcrPushPull"
    effect  = "Allow"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:CompleteLayerUpload",
      "ecr:GetDownloadUrlForLayer",
      "ecr:BatchGetImage",
      "ecr:DescribeImages",
      "ecr:InitiateLayerUpload",
      "ecr:PutImage",
      "ecr:UploadLayerPart",
      "ecr:ListImages"
    ]
    resources = concat(var.ecr_image_repo_arns, var.ecr_chart_repo_arns)
  }

  # (Opcional) describir/crear repos desde CI
  statement {
    sid     = "EcrDescribeRepos"
    effect  = "Allow"
    actions = ["ecr:DescribeRepositories"]
    resources = concat(var.ecr_image_repo_arns, var.ecr_chart_repo_arns)
  }

  dynamic "statement" {
    for_each = var.allow_ecr_create_repository ? [1] : []
    content {
      sid     = "EcrCreateRepository"
      effect  = "Allow"
      actions = ["ecr:CreateRepository"]
      resources = ["*"]
    }
  }

  # 👇 ESTE es el statement que te falta para el paso de kubeconfig del job
  statement {
    sid     = "EksDescribeAndUpdate"
    effect  = "Allow"
    actions = ["eks:DescribeCluster","eks:UpdateClusterConfig"]
    resources = var.eks_cluster_arns
  }
}

resource "aws_iam_policy" "gha_policy" {
  name   = "${var.role_name}-policy"
  policy = data.aws_iam_policy_document.gha_policy.json
  tags   = var.tags
}

resource "aws_iam_role_policy_attachment" "gha_attach" {
  role       = aws_iam_role.gha_deployer.name
  policy_arn = aws_iam_policy.gha_policy.arn
}

resource "aws_iam_role_policy_attachment" "attach" {
  role       = aws_iam_role.gha_deployer.name
  policy_arn = aws_iam_policy.gha_policy.arn
}


locals {
  image_repo_arns_sane = [for a in var.ecr_image_repo_arns : a if try(length(a) > 0, false)]
  chart_repo_arns_sane = [for a in var.ecr_chart_repo_arns : a if try(length(a) > 0, false)]
}

data "aws_iam_policy_document" "gha_permissions" {
  # ECR login token
  statement {
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  # ECR IMÁGENES (push/pull) por repo
  dynamic "statement" {
    for_each = local.image_repo_arns_sane
    content {
      actions = [
        "ecr:BatchCheckLayerAvailability",
        "ecr:BatchGetImage",
        "ecr:GetDownloadUrlForLayer",
        "ecr:InitiateLayerUpload",
        "ecr:UploadLayerPart",
        "ecr:CompleteLayerUpload",
        "ecr:PutImage"
      ]
      resources = [statement.value]
    }
  }

  # ECR CHARTS OCI (push) por repo (si lo usas)
  dynamic "statement" {
    for_each = local.chart_repo_arns_sane
    content {
      actions = [
        "ecr:BatchGetImage",
        "ecr:GetDownloadUrlForLayer",
        "ecr:InitiateLayerUpload",
        "ecr:UploadLayerPart",
        "ecr:CompleteLayerUpload",
        "ecr:PutImage"
      ]
      resources = [statement.value]
    }
  }

  # kubeconfig (eksctl/helm/kubectl lo usan)
  statement {
    actions   = ["eks:DescribeCluster"]
    resources = ["*"]
  }

  # (Opcional) logs mínimos del job
  dynamic "statement" {
    for_each = var.enable_cwlogs ? [1] : []
    content {
      actions   = ["logs:CreateLogGroup","logs:CreateLogStream","logs:PutLogEvents","logs:DescribeLogStreams"]
      resources = ["*"]
    }
  }
}
