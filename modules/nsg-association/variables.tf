# ============================================================
# NSG ASSOCIATION VARIABLES
# ============================================================

variable "nsg_associations" {
  description = "Subnet to NSG associations."
  type = map(object({
    subnet_key = string
    nsg_key    = string
  }))
  validation {
    condition     = length(var.nsg_associations) > 0
    error_message = "At least one NSG association must be defined."
  }
}

variable "subnets" {
  description = "Map of subnet key -> { id, name }"
  type = map(object({
    id   = string
    name = string
  }))
}

variable "network_security_groups" {
  description = "Map of NSG key -> { id, name }"
  type = map(object({
    id   = string
    name = string
  }))
}
