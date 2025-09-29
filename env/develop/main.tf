provider "aws" {
  alias  = "us_east_1"
  region = var.aws_region
}

########################################
# Nombre del clúster definido en el root
########################################
locals {
  cluster_name = "${var.project_name}-${var.env}"
  vpc_cidr     = var.vpc_cidr

  public_subnets_auto  = [for n in var.public_netnums : cidrsubnet(local.vpc_cidr, var.public_newbits, n)]
  private_subnets_auto = [for n in var.private_netnums : cidrsubnet(local.vpc_cidr, var.private_newbits, n)]

  public_subnets  = length(var.public_subnets_override) > 0 ? var.public_subnets_override : local.public_subnets_auto
  private_subnets = length(var.private_subnets_override) > 0 ? var.private_subnets_override : local.private_subnets_auto
}

terraform {
  required_providers {
    helm = {
      source  = "hashicorp/helm"
      version = ">= 2.10.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.29"
    }
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = ">= 4.0"
    }
  }
}


module "vpc_this" {
  source = "../../modules/vpc"

  name            = local.cluster_name
  cluster_name    = local.cluster_name
  vpc_cidr        = local.vpc_cidr
  public_subnets  = local.public_subnets
  private_subnets = local.private_subnets

  # AZs válidas para tu cuenta EKS (evita 1a)
  azs = ["us-east-1b", "us-east-1c"]
}


# EKS Cluster
# 1) Cluster primero
module "eks_cluster_this" {
  source = "../../modules/eks_cluster_this"

  name               = local.cluster_name
  kubernetes_version = var.kubernetes_version
  subnet_ids         = module.vpc_this.private_subnet_ids

  endpoint_public_access  = true
  endpoint_private_access = true

  public_access_cidrs     = var.public_access_cidrs

}

module "nodegroup_this" {
  source        = "../../modules/nodegroup_this"
  cluster_name  = local.cluster_name
  name          = "${var.project_name}-${var.env}-ng"
  node_role_arn = module.iam_roles_ci_this.node_role_arn
  subnet_ids    = module.vpc_this.private_subnet_ids

  desired_size = 2
  min_size     = 1
  max_size     = 3

  tags = { Project = var.project_name, Env = var.env }
}

# Bucket S3 versionado para charts Helm
module "s3_helm_repo_this" {
  source               = "../../modules/s3_helm_repo_this"
  bucket_name          = "stack-k8s-helm-repo-dev"
  env                  = var.env
  enable_public_policy = false # <- mantiene BPA feliz
}


# Roles IAM mínimos para CodeBuild y CodeDeploy
module "iam_roles_ci_this" {
  source           = "../../modules/iam_roles_ci_this"
  project_name     = var.project_name
  eks_cluster_name = module.eks_cluster_this.cluster_name
  helm_bucket_arn  = module.s3_helm_repo_this.bucket_arn
}



module "ecr_this" {
  source      = "../../modules/ecr_this"
  name_prefix = var.project_name
  env         = var.env

  app_repo_name = "demo-app"

  # Activa si vas a publicar charts Helm como OCI en ECR:
  create_charts_repo = true
  charts_repo_name   = "helm-charts"

  immutable             = true
  scan_on_push          = true
  keep_last             = 30
  untagged_max_age_days = 14
  keep_last_charts      = 20

  tags = {
    Owner = "Kode-Soul"
  }
}


# gha
module "gha_oidc_role" {
  source = "../../modules/gha_oidc_role"

  ecr_image_repo_arns = [module.ecr_this.app_repo_arn]
  ecr_chart_repo_arns = module.ecr_this.charts_repo_arn != null ? [module.ecr_this.charts_repo_arn] : [] # evita null

  # Crea el OIDC provider (true si no existe aún en la cuenta)
  create_oidc = true
  # existing_oidc_provider_arn = "arn:aws:iam::<ACCOUNT_ID>:oidc-provider/token.actions.githubusercontent.com"

  github_owner = "cetinakarlos"
  github_repo  = "terraform_eks_helm_back_front_stack"
  allowed_subs = [
    "ref:refs/heads/main",
    "ref:refs/tags/v*"
    ]

  role_name = "stack-k8s-develop-gha-deployer"

  # Restringe DescribeCluster a tu clúster EKS
  eks_cluster_arns = [
    "arn:aws:eks:us-east-1:111111222222:cluster/stack-k8s-develop"
  ]

  enable_cwlogs = false

  tags = {
    Project = var.project_name
    Env     = var.env
    Owner   = "Kode-Soul"
  }
}


# Datos del cluster para providers
data "aws_eks_cluster" "this" {
  name = local.cluster_name
}
data "aws_eks_cluster_auth" "this" {
  name = local.cluster_name
}

# Provider K8s (alias) para usar con helm
provider "kubernetes" {
  alias                  = "eks"
  host                   = data.aws_eks_cluster.this.endpoint
  cluster_ca_certificate = base64decode(data.aws_eks_cluster.this.certificate_authority[0].data)
  token                  = data.aws_eks_cluster_auth.this.token
}

provider "helm" {
  kubernetes = {
    host                   = data.aws_eks_cluster.this.endpoint
    cluster_ca_certificate = base64decode(data.aws_eks_cluster.this.certificate_authority[0].data)
    token                  = data.aws_eks_cluster_auth.this.token
  }
}


# OIDC del cluster para IRSA
data "tls_certificate" "eks_oidc" {
  url = data.aws_eks_cluster.this.identity[0].oidc[0].issuer
}

resource "aws_iam_openid_connect_provider" "eks" {
  url             = data.aws_eks_cluster.this.identity[0].oidc[0].issuer
  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.eks_oidc.certificates[0].sha1_fingerprint]
  lifecycle {
    ignore_changes = [thumbprint_list] # ← evita drift si AWS rota root/intermedio
  }  
}

module "irsa_alb_controller" {
  source            = "../../modules/irsa_aws_lb_controller"
  cluster_name      = local.cluster_name
  oidc_provider_arn = aws_iam_openid_connect_provider.eks.arn
  oidc_provider_url = data.aws_eks_cluster.this.identity[0].oidc[0].issuer
}


resource "helm_release" "aws_load_balancer_controller" {
  name             = "aws-load-balancer-controller"
  repository       = "https://aws.github.io/eks-charts"
  chart            = "aws-load-balancer-controller"
  namespace        = "kube-system"
  create_namespace = false

  # Pasamos los valores como YAML (compatible entre versiones del provider)
  values = [
    yamlencode({
      clusterName = local.cluster_name
      region      = var.aws_region
      vpcId       = module.vpc_this.vpc_id
      serviceAccount = {
        create = true
        name   = "aws-load-balancer-controller"
        annotations = {
          "eks.amazonaws.com/role-arn" = module.irsa_alb_controller.role_arn
        }
      }
    })
  ]

  depends_on = [module.irsa_alb_controller]
}


module "cdn_demo" {
  source = "../../modules/acm_cf_site"

  hosted_zone_id      = var.route53_zone_id
  domain_name         = var.cdn_domain_name
  alternative_names   = []
  origin_domain_name  = var.alb_dns_name
  origin_protocol_policy = "http-only"  # cambia a "https-only" si pones TLS en el ALB

  # TTLs bajos para app dinámica
  min_ttl     = 0
  default_ttl = 0
  max_ttl     = 0

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
  }
}
