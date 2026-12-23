# ============================================================
# SUBNET MODULE — INPUT VARIABLES
# ============================================================

variable "subnets" {
  description = "Map of subnet key -> configuration. Keys are logical identifiers used by downstream modules (NSG, route table, NIC)."
  type = map(object({
    name               = string
    vnet_key           = string
    resource_group_key = string
    address_prefixes   = list(string)

    private_endpoint_network_policies             = optional(string, "Disabled")
    private_link_service_network_policies_enabled = optional(bool, true)
    default_outbound_access_enabled               = optional(bool, true)

    service_endpoints = optional(list(string), [])

    delegations = optional(list(object({
      name         = string
      service_name = string
      actions      = list(string)
    })), [])
  }))

  validation {
    condition     = length(var.subnets) > 0
    error_message = "At least one subnet must be defined."
  }

  validation {
    condition = alltrue([
      for key, subnet in var.subnets :
      length(trimspace(subnet.name)) > 0
    ])
    error_message = "Every subnet must define a non-empty name."
  }

  validation {
    condition = alltrue([
      for key, subnet in var.subnets :
      length(subnet.name) <= 80
    ])
    error_message = "Subnet names must be 80 characters or fewer."
  }

  validation {
    condition = alltrue([
      for key, subnet in var.subnets :
      length(subnet.address_prefixes) > 0
    ])
    error_message = "Every subnet must define at least one address prefix CIDR."
  }

  validation {
    condition = alltrue([
      for key, subnet in var.subnets :
      alltrue([
        for cidr in subnet.address_prefixes :
        can(cidrhost(cidr, 0))
      ])
    ])
    error_message = "Every address_prefixes entry must be a valid CIDR notation."
  }

  validation {
    condition = alltrue([
      for key, subnet in var.subnets :
      contains(
        ["Disabled", "Enabled", "NetworkSecurityGroupEnabled", "RouteTableEnabled"],
        subnet.private_endpoint_network_policies
      )
    ])
    error_message = "private_endpoint_network_policies must be Disabled, Enabled, NetworkSecurityGroupEnabled, or RouteTableEnabled."
  }

  validation {
    condition = alltrue([
      for key, subnet in var.subnets :
      alltrue([
        for svc in subnet.service_endpoints :
        can(regex("^Microsoft\\.[A-Za-z]+$", svc))
      ])
    ])
    error_message = "Each service_endpoint must be a valid Azure service namespace (e.g. Microsoft.Storage)."
  }

  validation {
    condition = alltrue([
      for key, subnet in var.subnets :
      alltrue([
        for d in subnet.delegations :
        contains(
          [
            "Microsoft.Web/serverFarms",
            "Microsoft.ContainerInstance/containerGroups",
            "Microsoft.Network/dnsResolvers",
            "Microsoft.Sql/managedInstances",
            "Microsoft.Web/hostingEnvironments",
          ],
          d.service_name
        )
      ])
    ])
    error_message = "delegations.service_name must be a supported Azure delegation namespace."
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