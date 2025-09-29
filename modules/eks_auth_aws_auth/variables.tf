variable "cluster_name"  { type = string }
variable "node_role_arn" { type = string }

variable "map_role_gha" {
  description = "Entrada opcional extra en mapRoles (rol CI/CD)"
  type = object({
    rolearn  = string
    username = string
    groups   = list(string)
  })
  default = null
}
    