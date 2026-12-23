# ============================================================
# NETWORK INTERFACE MODULE — INPUT VARIABLES
# ============================================================

variable "network_interfaces" {
  description = "Map of NIC key -> configuration. Keys are logical identifiers used by VM modules."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string

    ip_configuration = object({
      name                          = string
      private_ip_address_allocation = string
      private_ip_address            = optional(string, null)
      public_ip_key                 = optional(string, "")
      primary                       = optional(bool, true)
    })
  }))

  validation {
    condition     = length(var.network_interfaces) > 0
    error_message = "At least one Network Interface must be defined."
  }

  validation {
    condition = alltrue([
      for key, nic in var.network_interfaces :
      length(trimspace(nic.name)) > 0
    ])
    error_message = "Every NIC must define a non-empty name."
  }

  validation {
    condition = alltrue([
      for key, nic in var.network_interfaces :
      contains(["Dynamic", "Static"], nic.ip_configuration.private_ip_address_allocation)
    ])
    error_message = "private_ip_address_allocation must be 'Dynamic' or 'Static'."
  }

  validation {
    condition = alltrue([
      for key, nic in var.network_interfaces :
      nic.ip_configuration.private_ip_address_allocation != "Static" ||
      try(nic.ip_configuration.private_ip_address, null) != null
    ])
    error_message = "private_ip_address is required when private_ip_address_allocation is 'Static'."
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

variable "public_ips" {
  description = "Map of public IP key -> { id, name, ip_address, fqdn, zones, sku }. Consumed from module.public_ip output."
  type = map(object({
    id         = string
    name       = string
    ip_address = string
    fqdn       = string
    zones      = list(string)
    sku        = string
  }))
  default = {}
}

variable "common_tags" {
  description = "Governance tags applied to all resources."
  type        = map(string)
  default     = {}
}