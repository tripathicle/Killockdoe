# ============================================================
# KEY VAULT MODULE — INPUT VARIABLES
# ============================================================

variable "key_vaults" {
  description = "Map of Key Vault key -> configuration."
  type = map(object({
    name               = string
    resource_group_key = string

    sku_name = optional(string, "standard")

    soft_delete_retention_days = optional(number, 90)
    purge_protection_enabled   = optional(bool, true)

    public_network_access_enabled = optional(bool, false)

    enabled_for_disk_encryption     = optional(bool, false)
    enabled_for_deployment          = optional(bool, true)
    enabled_for_template_deployment = optional(bool, true)

    # AzureRM 5.x: renamed from enable_rbac_authorization
    rbac_authorization_enabled = optional(bool, true)
  }))

  validation {
    condition     = length(var.key_vaults) > 0
    error_message = "At least one Key Vault must be defined."
  }

  validation {
    condition = alltrue([
      for key, kv in var.key_vaults :
      can(regex("^[a-zA-Z0-9-]{3,24}$", kv.name))
    ])
    error_message = "Every Key Vault name must be 3-24 characters, alphanumeric and hyphens only."
  }

  validation {
    condition = alltrue([
      for key, kv in var.key_vaults :
      contains(["standard", "premium"], kv.sku_name)
    ])
    error_message = "sku_name must be 'standard' or 'premium'."
  }

  validation {
    condition = alltrue([
      for key, kv in var.key_vaults :
      kv.soft_delete_retention_days >= 7 && kv.soft_delete_retention_days <= 90
    ])
    error_message = "soft_delete_retention_days must be between 7 and 90."
  }

  validation {
    condition = alltrue([
      for key, kv in var.key_vaults :
      kv.purge_protection_enabled == true
    ])
    error_message = "purge_protection_enabled must be true."
  }

  validation {
    condition = alltrue([
      for key, kv in var.key_vaults :
      kv.public_network_access_enabled == false
    ])
    error_message = "public_network_access_enabled must be false."
  }

  validation {
    condition = alltrue([
      for key, kv in var.key_vaults :
      kv.rbac_authorization_enabled == true
    ])
    error_message = "rbac_authorization_enabled must be true."
  }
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