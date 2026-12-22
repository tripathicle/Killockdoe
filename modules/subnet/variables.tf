# ============================================================
# SUBNET VARIABLES
# ============================================================

variable "subnets" {
  description = "Subnet configuration (Hub and/or Spoke)."
  type = map(object({
    name               = string
    vnet_key           = string
    resource_group_key = string

    address_prefixes = list(string)

    private_endpoint_network_policies             = optional(string, "Disabled")
    private_link_service_network_policies_enabled = optional(bool, true)

    service_endpoints = optional(list(string), [])
  }))
  validation {
    condition     = length(var.subnets) > 0
    error_message = "At least one subnet must be defined."
  }
  validation {
    condition     = alltrue([for key, subnet in var.subnets : length(trimspace(subnet.name)) > 0])
    error_message = "Each subnet name must be non-empty."
  }
  validation {
    condition     = alltrue([for key, subnet in var.subnets : length(subnet.name) <= 80])
    error_message = "Subnet names must be 80 characters or less."
  }
  validation {
    condition     = alltrue([for key, subnet in var.subnets : length(subnet.address_prefixes) > 0])
    error_message = "Each subnet must define at least one address prefix CIDR."
  }
  validation {
    condition     = alltrue([for key, subnet in var.subnets : alltrue([for cidr in subnet.address_prefixes : can(cidrhost(cidr, 0))])])
    error_message = "Each subnet address_prefix must be a valid CIDR notation."
  }
  validation {
    condition     = alltrue([for key, subnet in var.subnets : contains(["Disabled", "Enabled"], subnet.private_endpoint_network_policies)])
    error_message = "private_endpoint_network_policies must be 'Disabled' or 'Enabled'."
  }
}

variable "vnets" {
  description = "Map of VNet key -> { id, name }"
  type = map(object({
    id   = string
    name = string
  }))
}

variable "resource_groups" {
  description = "Map of resource group key -> { id, name, location }"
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
