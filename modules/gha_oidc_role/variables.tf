variable "create_oidc" {
  description = "Crear el OIDC provider de GitHub en esta cuenta"
  type        = bool
  default     = true
}

variable "existing_oidc_provider_arn" {
  description = "ARN de un OIDC provider existente (si create_oidc=false)"
  type        = string
  default     = null
}

variable "github_owner" {
  description = "Organización/usuario de GitHub (owner)"
  type        = string
}

variable "github_repo" {
  description = "Nombre del repositorio de GitHub"
  type        = string
}

variable "allowed_subs" {
  description = <<EOT
Lista de sufijos para la claim 'sub' a permitir. Ejemplos:
- "ref:refs/heads/main"
- "ref:refs/heads/develop"
- "ref:refs/tags/v*"
EOT
  type        = list(string)
  default     = ["ref:refs/heads/main"]
}

variable "role_name" {
  description = "Nombre del rol IAM a crear (asumido por GitHub Actions)"
  type        = string
  default     = "gha-eks-deployer"
}

variable "ecr_image_repo_arns" {
  description = "ARNs de repos ECR para IMÁGENES (push/pull)"
  type        = list(string)
  default     = []
}

variable "ecr_chart_repo_arns" {
  description = "ARNs de repos ECR para CHARTS OCI (push)"
  type        = list(string)
  default     = []
}

variable "eks_cluster_arns" {
  description = "ARNs de clústeres EKS donde se hará deploy (Describe)"
  type        = list(string)
  default     = ["*"] # puedes restringir pasando el ARN exacto
}

variable "enable_cwlogs" {
  description = "Habilitar permisos mínimos de CloudWatch Logs"
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags opcionales"
  type        = map(string)
  default     = {}
}

variable "allow_ecr_create_repository" { 
  type = bool 
  default = false 
}

