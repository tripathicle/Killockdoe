# ============================================================
# VNET MODULE — INPUT VARIABLES
# ============================================================

variable "vnets" {
  description = "Map of VNet key -> configuration. Keys are logical identifiers used by downstream modules (subnet, peering, etc.)."
  type = map(object({
    name               = string
    resource_group_key = string
    address_space      = list(string)
  }))

  validation {
    condition     = length(var.vnets) > 0
    error_message = "At least one Virtual Network must be defined."
  }

  validation {
    condition = alltrue([
      for key, vnet in var.vnets :
      length(trimspace(vnet.name)) > 0
    ])
    error_message = "Each VNet name must be non-empty."
  }

  validation {
    condition = alltrue([
      for key, vnet in var.vnets :
      length(vnet.name) <= 80
    ])
    error_message = "VNet names must be 80 characters or fewer."
  }

  validation {
    condition = alltrue([
      for key, vnet in var.vnets :
      length(vnet.address_space) > 0
    ])
    error_message = "Each VNet must define at least one address space CIDR."
  }

  validation {
    condition = alltrue([
      for key, vnet in var.vnets :
      alltrue([
        for cidr in vnet.address_space :
        can(cidrhost(cidr, 0))
      ])
    ])
    error_message = "Each VNet address_space entry must be a valid CIDR notation."
  }
}

variable "resource_groups" {
  description = "Map of resource group key -> { id, name, location }. Consumed from module.resource_group output."
  type = map(object({
    id       = string
    name     = string
    location = string
  }))
}

variable "common_tags" {
  description = "Governance tags applied to all resources."
  type        = map(string)
  default     = {}
}