variable "cluster_name" { 
    type = string 
    }
variable "cluster_version" { 
    type = string 
    default = null
    }
variable "subnet_ids" { 
    type = list(string) 
    }

variable "desired_size" { 
    type = number 
    }
variable "min_size" { 
    type = number 
    }
variable "max_size" { 
    type = number 
    }

variable "name"         { type = string }
variable "node_role_arn" { type = string }
variable "ami_type"      { 
    type = string  
    default = "AL2_x86_64" 
    }
variable "capacity_type" { 
    type = string  
    default = "ON_DEMAND" 
    }
variable "disk_size"     { 
    type = number  
    default = 20 
    }
variable "instance_types" {
  type    = list(string)
  default = ["t3.medium"]
}

variable "labels" {
  type    = map(string)
  default = {}
}

variable "taints" {
  type = list(object({
    key    = string
    value  = string
    effect = string
  }))
  default = []
}

variable "max_unavailable" { 
    type = number 
    default = 1 
    }

variable "tags" {
  type    = map(string)
  default = {}
}
