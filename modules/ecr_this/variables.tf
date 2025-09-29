variable "name_prefix" {
  description = "Prefijo lógico del proyecto (se usa como carpeta en ECR)"
  type        = string
}

variable "env" {
  description = "Ambiente (develop/stage/prod)"
  type        = string
}

variable "app_repo_name" {
  description = "Nombre del repo para la imagen de la app"
  type        = string
  default     = "demo-app"
}

variable "charts_repo_name" {
  description = "Nombre del repo para publicar charts Helm como OCI"
  type        = string
  default     = "helm-charts"
}

variable "create_charts_repo" {
  description = "Si true, crea repo OCI para charts Helm"
  type        = bool
  default     = false
}

variable "immutable" {
  description = "Si true, el repo app es inmutable (recomendado)"
  type        = bool
  default     = false
}

variable "scan_on_push" {
  description = "Security scan de imágenes al push"
  type        = bool
  default     = true
}

variable "keep_last" {
  description = "Cuántas imágenes etiquetadas conservar (por patrón)"
  type        = number
  default     = 30
}

variable "untagged_max_age_days" {
  description = "Días para expirar untagged"
  type        = number
  default     = 14
}

variable "keep_last_charts" {
  description = "Cuántas versiones de charts conservar"
  type        = number
  default     = 20
}

variable "tags" {
  description = "Tags adicionales"
  type        = map(string)
  default     = {}
}

# añade esto
variable "chart_tag_prefixes" {
  description = "Prefijos de tags para charts OCI (lifecycle)"
  type        = list(string)
  default     = ["v", "prod", "stg", "dev", "release"]
}
