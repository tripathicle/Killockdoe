# ============================================================
# PRIVATE ACCESS VARIABLES
# ============================================================

variable "private_endpoints" {
  description = "Azure Private Endpoint configuration."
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
  description = "Private DNS Zones required for private Azure services."
  type = map(object({
    name               = string
    resource_group_key = string
  }))
  validation {
    condition     = length(var.private_dns_zones) > 0
    error_message = "At least one Private DNS Zone must be defined."
  }
  validation {
    condition     = alltrue([for key, zone in var.private_dns_zones : length(trimspace(zone.name)) > 0])
    error_message = "Each Private DNS Zone name must be non-empty."
  }
}

variable "private_dns_zone_vnet_links" {
  description = "Private DNS Zone to Virtual Network links."
  type = map(object({
    dns_zone_key = string
    vnet_key     = string

    registration = optional(bool, false)
  }))
}

variable "resource_groups" {
  description = "Map of resource group key -> { id, name }"
  type = map(object({
    id   = string
    name = string
  }))
}

variable "subnets" {
  description = "Map of subnet key -> { id, name }"
  type = map(object({
    id   = string
    name = string
  }))
}

variable "vnets" {
  description = "Map of VNet key -> { id, name }"
  type = map(object({
    id   = string
    name = string
  }))
}

variable "tags" {
  description = "Common tags applied to all resources."
  type        = map(string)
  default     = {}
}
