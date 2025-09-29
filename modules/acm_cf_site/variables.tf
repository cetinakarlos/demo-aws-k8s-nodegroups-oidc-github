variable "hosted_zone_id" {
  description = "Route53 Hosted Zone ID (mydomain.com)"
  type        = string
}

variable "domain_name" {
  description = "FQDN a publicar (ej: demo.mydomain.com)"
  type        = string
}

variable "alternative_names" {
  description = "SANs opcionales"
  type        = list(string)
  default     = []
}

variable "origin_domain_name" {
  description = "DNS del origen (tu ALB del Ingress)"
  type        = string
}

variable "origin_protocol_policy" {
  description = "http-only | https-only | match-viewer"
  type        = string
  default     = "http-only"
}

variable "default_ttl" { 
    type = number
    default = 0 
    }
variable "max_ttl"     { 
    type = number
    default = 0 
    }
variable "min_ttl"     { 
    type = number
    default = 0 
    }

variable "price_class" {
  description = "PriceClass_100 | PriceClass_200 | PriceClass_All"
  type        = string
  default     = "PriceClass_100"
}

variable "enable_logging" {
  type    = bool
  default = false
}
variable "log_bucket" {
  type        = string
  default     = null
  description = "S3 bucket para logs (si enable_logging=true)"
}
