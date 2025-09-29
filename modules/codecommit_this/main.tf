variable "enable" {
  type    = bool
  default = false
}

resource "aws_codecommit_repository" "this" {
  count           = var.enable ? 1 : 0
  repository_name = var.name
  description     = var.description
  tags = {
    Project = var.name
    Env     = "develop"
  }
}
