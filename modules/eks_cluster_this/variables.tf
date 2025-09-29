variable "name" { 
    type = string 
    }
variable "subnet_ids" { 
    type = list(string) 
    }
variable "endpoint_public_access" { 
    type = bool 
    default = true 
    }
variable "kubernetes_version" { 
    type = string 
    }

variable "endpoint_private_access" {
  type    = bool
  default = true
}

variable "public_access_cidrs" {
  type    = list(string)
  default = [] # si viene vacío, pondremos ["0.0.0.0/0"] dentro del resource
}
