# ============================================================
# PRIVATE ACCESS MODULE — INPUT VARIABLES
# ============================================================

variable "private_endpoints" {
  description = "Map of Private Endpoint key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string

    private_service_connection = object({
      name                           = string
      private_connection_resource_id = string
      subresource_names              = list(string)
      is_manual_connection           = bool
    })

    private_dns_zone_group = object({
      name         = string
      dns_zone_key = string
    })
  }))
  default = {}
}

variable "private_dns_zones" {
  description = "Map of Private DNS Zone key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
  }))

  validation {
    condition     = length(var.private_dns_zones) > 0
    error_message = "At least one Private DNS Zone must be defined."
  }

  validation {
    condition = alltrue([
      for key, zone in var.private_dns_zones :
      length(trimspace(zone.name)) > 0
    ])
    error_message = "Each Private DNS Zone name must be non-empty."
  }
}

variable "private_dns_zone_vnet_links" {
  description = "Map of Private DNS Zone VNet Link key -> configuration."
  type = map(object({
    dns_zone_key = string
    vnet_key     = string
    registration = optional(bool, false)
  }))
  default = {}
}

variable "resource_groups" {
  description = "Map of resource group key -> { id, name, location }."
  type = map(object({
    id       = string
    name     = string
    location = string
  }))
}

variable "subnets" {
  description = "Map of subnet key -> { id, name, address_prefixes, vnet_key, resource_group_name }."
  type = map(object({
    id                  = string
    name                = string
    address_prefixes    = list(string)
    vnet_key            = string
    resource_group_name = string
  }))
}

variable "vnets" {
  description = "Map of VNet key -> { id, name, location, address_space, resource_group_name }."
  type = map(object({
    id                  = string
    name                = string
    location            = string
    address_space       = list(string)
    resource_group_name = string
  }))
}

variable "common_tags" {
  description = "Governance tags applied to all resources."
  type        = map(string)
  default     = {}
}