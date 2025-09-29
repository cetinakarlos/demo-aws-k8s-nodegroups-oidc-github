variable "bucket_name" {
  description = "Nombre del bucket para el repo Helm (o assets)"
  type        = string
}

variable "env" {
  description = "Ambiente (develop/stage/prod)"
  type        = string
}

variable "tags" {
  description = "Tags adicionales"
  type        = map(string)
  default     = {}
}

variable "enable_public_policy" {
  description = "Si true, aplica policy pública de lectura (incompatible con BPA de cuenta)"
  type        = bool
  default     = false
}