# ============================================================
# VNET PEERING MODULE — INPUT VARIABLES
# ============================================================

variable "vnet_peerings" {
  description = "Map of peering key -> configuration. Keys must match entries in var.remote_vnet_ids."
  type = map(object({
    name                           = string
    source_vnet_key                = string
    source_vnet_resource_group_key = string
    remote_vnet_key                = string

    allow_virtual_network_access = optional(bool, true)
    allow_forwarded_traffic      = optional(bool, true)
    allow_gateway_transit        = optional(bool, false)
    use_remote_gateways          = optional(bool, false)

    peer_complete_virtual_networks_enabled = optional(bool, true)
    only_ipv6_peering_enabled              = optional(bool, false)
  }))

  validation {
    condition     = length(var.vnet_peerings) > 0
    error_message = "At least one VNet peering must be defined."
  }

  validation {
    condition = alltrue([
      for key, peering in var.vnet_peerings :
      length(trimspace(peering.name)) > 0
    ])
    error_message = "Every peering must define a non-empty name."
  }

  validation {
    condition = alltrue([
      for key, peering in var.vnet_peerings :
      peering.source_vnet_key != peering.remote_vnet_key
    ])
    error_message = "source_vnet_key and remote_vnet_key must be different (cannot peer a VNet to itself)."
  }
}

variable "vnets" {
  description = "Map of VNet key -> { id, name, location, address_space, resource_group_name }. Consumed from module.vnet output."
  type = map(object({
    id                  = string
    name                = string
    location            = string
    address_space       = list(string)
    resource_group_name = string
  }))
}

variable "remote_vnet_ids" {
  description = "Map of peering key -> remote VNet resource ID. Resolved in locals.tf; static at plan time."
  type        = map(string)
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
  description = "Governance tags applied to all resources. VNet peering does not support tags, so this is accepted for module interface consistency."
  type        = map(string)
  default     = {}
}