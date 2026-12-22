# ============================================================
# BASTION VARIABLES
# ============================================================

variable "location" {
  description = "Azure region"
  type        = string
}

variable "bastions" {
  description = "Azure Bastion configuration (Hub)."
  type = map(object({
    name               = string
    resource_group_key = string
    subnet_key         = string               # AzureBastionSubnet
    public_ip_key      = optional(string, "") # derived from bastion public IP

    sku = optional(string, "Standard")

    zones = optional(list(string), ["1", "2", "3"])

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
    condition     = alltrue([for key, bastion in var.bastions : contains(["Standard"], bastion.sku)])
    error_message = "Bastion sku must be 'Standard' (Basic is not recommended for production)."
  }
  validation {
    condition     = alltrue([for key, bastion in var.bastions : alltrue([for zone in bastion.zones : contains(["1", "2", "3"], zone)])])
    error_message = "Bastion zones must contain only '1', '2', or '3'."
  }
}

variable "subnets" {
  description = "Map of subnet key -> { id, name }"
  type = map(object({
    id   = string
    name = string
  }))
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
