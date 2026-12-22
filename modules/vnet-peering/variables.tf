# ============================================================
# VNET PEERING VARIABLES
# ============================================================

variable "vnet_peerings" {
  description = "Bidirectional VNet peering configuration (hub-to-spoke and spoke-to-hub)."
  type = map(object({
    name                           = string
    source_vnet_key                = string
    source_vnet_resource_group_key = string
    remote_vnet_key                = string

    allow_virtual_network_access = optional(bool, true)
    allow_forwarded_traffic      = optional(bool, true)
    allow_gateway_transit        = optional(bool, false)
    use_remote_gateways          = optional(bool, false)
  }))
  validation {
    condition     = length(var.vnet_peerings) > 0
    error_message = "At least one VNet peering must be defined."
  }
  validation {
    condition     = alltrue([for key, peering in var.vnet_peerings : peering.source_vnet_key != peering.remote_vnet_key])
    error_message = "VNet peering source and remote VNet keys must be different (cannot peer a VNet to itself)."
  }
}

variable "vnets" {
  description = "Map of VNet key -> { id, name }"
  type = map(object({
    id   = string
    name = string
  }))
}

variable "remote_vnet_ids" {
  description = "Map of peering key -> remote VNet resource ID (resolved in locals.tf, static at plan time)"
  type        = map(string)
}

variable "resource_groups" {
  description = "Map of resource group key -> { id, name }"
  type = map(object({
    id   = string
    name = string
  }))
}

variable "common_tags" {
  description = "Governance tags applied to all resources."
  type        = map(string)
  default     = {}
}
