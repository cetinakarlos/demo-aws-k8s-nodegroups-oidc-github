variable "project_name" {
  type = string
}
variable "env" {
  type = string
}
variable "aws_region" {
  type = string
}
variable "private_subnets" {
  type    = list(string)
  default = ["10.30.1.0/24", "10.30.2.0/24"]
}
variable "public_subnets" {
  type    = list(string)
  default = ["10.30.11.0/24", "10.30.12.0/24"]
}
variable "k8s_version" {
  type    = string
  default = "1.30"
}
variable "node_instance_types" {
  type    = list(string)
  default = ["t3.large"]
}
variable "desired_size" {
  type    = number
  default = 2
}
variable "min_size" {
  type    = number
  default = 2
}
variable "max_size" {
  type    = number
  default = 6
}
variable "allowed_cidrs" {
  type    = list(string)
  default = ["0.0.0.0/0"]
}
variable "helm_bucket_name" {
  type = string
}
variable "github_repo_https" {
  type = string
} # e.g. https://github.com/user/repo.git
variable "kubernetes_version" {
  description = "Versión de Kubernetes para el clúster/nodegroups (ej: 1.30)"
  type        = string
  default     = "1.30"
}

variable "vpc_cidr" {
  description = "CIDR de la VPC"
  type        = string
  default     = "10.30.0.0/16"
}

# Derivación automática del subnetting
variable "public_newbits" {
  type        = number
  default     = 2 # p.ej. /24 -> /26 ; /20 -> /24
  description = "Bits a agregar para el tamaño de subnets públicas"
}

variable "private_newbits" {
  type        = number
  default     = 2
  description = "Bits a agregar para el tamaño de subnets privadas"
}

variable "public_netnums" {
  type        = list(number)
  default     = [0, 1] # dos públicas
  description = "Índices de subnets públicas dentro del esquema derivado"
}

variable "private_netnums" {
  type        = list(number)
  default     = [2, 3] # dos privadas
  description = "Índices de subnets privadas dentro del esquema derivado"
}

# Overrides opcionales; si los dejas vacíos, se usa la derivación
variable "public_subnets_override" {
  type        = list(string)
  default     = []
  description = "CIDRs públicas fijas (opcional)"
}

variable "private_subnets_override" {
  type        = list(string)
  default     = []
  description = "CIDRs privadas fijas (opcional)"
}

variable "public_access_cidrs" {
  type        = list(string)
  description = "CIDRs permitidos para el endpoint público del API server"
  default     = []
}

variable "route53_zone_id" { type = string }
variable "cdn_domain_name" { type = string } # ej: demo.mydomain.com
variable "alb_dns_name"    { type = string } # DNS del ALB (desde el Ingress)
