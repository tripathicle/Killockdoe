# ============================================================
# KEY VAULT VARIABLES
# ============================================================

variable "location" {
  description = "Azure region"
  type        = string
}

variable "key_vaults" {
  description = "Azure Key Vault configuration (enterprise security enforced)."
  type = map(object({
    name               = string
    resource_group_key = string

    sku_name = optional(string, "standard")

    soft_delete_retention_days = optional(number, 90)
    purge_protection_enabled   = optional(bool, true) # enforced true

    public_network_access_enabled = optional(bool, false) # enforced false

    enabled_for_disk_encryption     = optional(bool, false)
    enabled_for_deployment          = optional(bool, true)
    enabled_for_template_deployment = optional(bool, true)

    enable_rbac_authorization = optional(bool, true) # enforced true
  }))
  validation {
    condition     = length(var.key_vaults) > 0
    error_message = "At least one Key Vault must be defined."
  }
  validation {
    condition     = alltrue([for key, kv in var.key_vaults : contains(["standard", "premium"], kv.sku_name)])
    error_message = "Key Vault sku_name must be 'standard' or 'premium'."
  }
  validation {
    condition     = alltrue([for key, kv in var.key_vaults : kv.soft_delete_retention_days >= 7 && kv.soft_delete_retention_days <= 90])
    error_message = "Key Vault soft_delete_retention_days must be between 7 and 90."
  }
  validation {
    condition     = alltrue([for key, kv in var.key_vaults : kv.purge_protection_enabled == true])
    error_message = "Key Vault purge_protection_enabled must be true (enterprise security requirement)."
  }
  validation {
    condition     = alltrue([for key, kv in var.key_vaults : kv.public_network_access_enabled == false])
    error_message = "Key Vault public_network_access_enabled must be false (private access only)."
  }
  validation {
    condition     = alltrue([for key, kv in var.key_vaults : kv.enable_rbac_authorization == true])
    error_message = "Key Vault enable_rbac_authorization must be true (RBAC required, replaces access policies)."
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
