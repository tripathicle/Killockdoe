# ============================================================
# AZURE BASTION MODULE — INPUT VARIABLES
# ============================================================

variable "bastions" {
  description = "Map of Bastion key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string
    public_ip_key      = string

    sku         = optional(string, "Standard")
    scale_units = optional(number, 2)
    zones       = optional(list(string), ["1", "2", "3"])

    copy_paste_enabled     = optional(bool, true)
    file_copy_enabled      = optional(bool, true)
    ip_connect_enabled     = optional(bool, true)
    shareable_link_enabled = optional(bool, false)
    tunneling_enabled      = optional(bool, true)
  }))

  validation {
    condition     = length(var.bastions) > 0
    error_message = "At least one Bastion must be defined."
  }

  validation {
    condition = alltrue([
      for key, bastion in var.bastions :
      contains(["Standard", "Premium"], bastion.sku)
    ])
    error_message = "Bastion sku must be 'Standard' or 'Premium'."
  }

  validation {
    condition = alltrue([
      for key, bastion in var.bastions :
      bastion.scale_units >= 2 && bastion.scale_units <= 50
    ])
    error_message = "scale_units must be between 2 and 50."
  }

  validation {
    condition = alltrue([
      for key, bastion in var.bastions :
      alltrue([
        for zone in bastion.zones :
        contains(["1", "2", "3"], zone)
      ])
    ])
    error_message = "zones must contain only '1', '2', or '3'."
  }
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

variable "public_ips" {
  description = "Map of public IP key -> { id, name, ip_address, fqdn, zones, sku }."
  type = map(object({
    id         = string
    name       = string
    ip_address = string
    fqdn       = string
    zones      = list(string)
    sku        = string
  }))
}

variable "resource_groups" {
  description = "Map of resource group key -> { id, name, location }."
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