# ============================================================
# PUBLIC IP VARIABLES
# ============================================================

variable "location" {
  description = "Azure region"
  type        = string
}

variable "public_ips" {
  description = "Public IP configuration (AGW and Bastion only)."
  type = map(object({
    name               = string
    resource_group_key = string

    allocation_method = optional(string, "Static")
    sku               = optional(string, "Standard")
    zones             = optional(list(string), [])
  }))
  validation {
    condition     = length(var.public_ips) > 0
    error_message = "At least one Public IP must be defined."
  }
  validation {
    condition     = alltrue([for key, pip in var.public_ips : contains(["Static", "Dynamic"], pip.allocation_method)])
    error_message = "Public IP allocation_method must be 'Static' or 'Dynamic'."
  }
  validation {
    condition     = alltrue([for key, pip in var.public_ips : contains(["Standard", "Basic"], pip.sku)])
    error_message = "Public IP sku must be 'Standard' or 'Basic'."
  }
  validation {
    condition     = alltrue([for key, pip in var.public_ips : alltrue([for zone in pip.zones : contains(["1", "2", "3"], zone)])])
    error_message = "Public IP zones must contain only '1', '2', or '3'."
  }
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
