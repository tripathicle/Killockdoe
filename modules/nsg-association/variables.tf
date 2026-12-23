# ============================================================
# NSG ASSOCIATION MODULE — INPUT VARIABLES
# ============================================================

variable "nsg_associations" {
  description = "Map of association key -> { subnet_key, nsg_key }. Keys are logical identifiers; both referenced keys must exist in var.subnets and var.network_security_groups."
  type = map(object({
    subnet_key = string
    nsg_key    = string
  }))

  validation {
    condition     = length(var.nsg_associations) > 0
    error_message = "At least one NSG association must be defined."
  }

  validation {
    condition = alltrue([
      for key, assoc in var.nsg_associations :
      length(trimspace(assoc.subnet_key)) > 0
    ])
    error_message = "Every NSG association must define a non-empty subnet_key."
  }

  validation {
    condition = alltrue([
      for key, assoc in var.nsg_associations :
      length(trimspace(assoc.nsg_key)) > 0
    ])
    error_message = "Every NSG association must define a non-empty nsg_key."
  }
}

variable "subnets" {
  description = "Map of subnet key -> { id, name, address_prefixes, vnet_key, resource_group_name }. Consumed from module.subnet output."
  type = map(object({
    id                  = string
    name                = string
    address_prefixes    = list(string)
    vnet_key            = string
    resource_group_name = string
  }))
}

variable "network_security_groups" {
  description = "Map of NSG key -> { id, name, resource_group_name }. Consumed from module.nsg output."
  type = map(object({
    id                  = string
    name                = string
    resource_group_name = string
  }))
}