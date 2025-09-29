variable "name" {
  description = "Nombre lógico/base para la VPC (tags, prefijos)"
  type        = string
  default     = null
}

variable "cluster_name" {
  description = "Nombre del clúster (para tags k8s). Si no se pasa, usa 'name'."
  type        = string
  default     = null
}

variable "cidr_block" {
  description = "Alias del CIDR de la VPC (compat). Si no se pasa, usa vpc_cidr."
  type        = string
  default     = null
}

variable "public_subnets" {
  description = "Lista de CIDRs públicas (mismo largo que azs públicas)"
  type        = list(string)
}

variable "private_subnets" {
  description = "Lista de CIDRs privadas (mismo largo que azs privadas)"
  type        = list(string)
}

variable "azs" {
  description = "AZs donde crear subnets (ej: [\"us-east-1b\",\"us-east-1c\"])"
  type        = list(string)
}

# VPC base (usa la que no se solape: p.ej., 10.30.12.0/24 o 10.30.12.0/20)
variable "vpc_cidr" {
  type        = string
  description = "CIDR de la VPC (no solapado)"
}

# Derivación automática con cidrsubnet (si NO usas overrides)
# newbits = cuántos bits agregar al prefijo de la VPC para obtener el tamaño de cada subnet
variable "public_newbits" {
  type        = number
  default     = 2  # ejemplo: en /24 -> /26 ; en /20 -> /24
  description = "Bits a agregar para tamaño de subnets públicas"
}

variable "private_newbits" {
  type        = number
  default     = 2  # ejemplo: en /24 -> /26 ; en /20 -> /24
  description = "Bits a agregar para tamaño de subnets privadas"
}

# netnums = índices de cada subnet dentro del esquema derivado
variable "public_netnums" {
  type        = list(number)
  default     = [0, 1]   # 2 subnets públicas
}

variable "private_netnums" {
  type        = list(number)
  default     = [2, 3]   # 2 subnets privadas
}

# Overrides opcionales: si los rellenas, se usan tal cual (sin calcular nada)
variable "public_subnets_override" {
  type        = list(string)
  default     = []
  description = "CIDRs públicas fijas (opcional). Si no está vacío, se ignoran los cálculos."
}

variable "private_subnets_override" {
  type        = list(string)
  default     = []
  description = "CIDRs privadas fijas (opcional). Si no está vacío, se ignoran los cálculos."
}
