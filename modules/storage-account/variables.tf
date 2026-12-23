# ============================================================
# STORAGE ACCOUNT MODULE — INPUT VARIABLES
# ============================================================

variable "storage_accounts" {
  description = "Map of storage account key -> configuration."
  type = map(object({
    name                     = string
    resource_group_key       = string
    account_tier             = string
    account_replication_type = string
    access_tier              = string
    min_tls_version          = string
    public_network_access    = string
    account_kind             = optional(string, "StorageV2")
    is_hns_enabled           = optional(bool, false)
    shared_access_key_enabled = optional(bool, true)
  }))

  validation {
    condition     = length(var.storage_accounts) > 0
    error_message = "At least one storage account must be defined."
  }

  validation {
    condition = alltrue([
      for key, sa in var.storage_accounts :
      can(regex("^[a-z0-9]{3,24}$", sa.name))
    ])
    error_message = "Every storage account name must be 3-24 chars, lowercase alphanumeric only."
  }

  validation {
    condition = alltrue([
      for key, sa in var.storage_accounts :
      contains(["Standard", "Premium"], sa.account_tier)
    ])
    error_message = "account_tier must be 'Standard' or 'Premium'."
  }

  validation {
    condition = alltrue([
      for key, sa in var.storage_accounts :
      contains(["LRS", "GRS", "RAGRS", "ZRS", "GZRS", "RA-GZRS"], sa.account_replication_type)
    ])
    error_message = "account_replication_type must be LRS, GRS, RAGRS, ZRS, GZRS, or RA-GZRS."
  }

  validation {
    condition = alltrue([
      for key, sa in var.storage_accounts :
      contains(["Hot", "Cool", "Cold", "Archive"], sa.access_tier)
    ])
    error_message = "access_tier must be Hot, Cool, Cold, or Archive."
  }

  validation {
    condition = alltrue([
      for key, sa in var.storage_accounts :
      sa.min_tls_version == "TLS1_2"
    ])
    error_message = "min_tls_version must be 'TLS1_2'."
  }

  validation {
    condition = alltrue([
      for key, sa in var.storage_accounts :
      contains(["Enabled", "Disabled", "SecuredByPerimeter"], sa.public_network_access)
    ])
    error_message = "public_network_access must be 'Enabled', 'Disabled', or 'SecuredByPerimeter'."
  }

  validation {
    condition = alltrue([
      for key, sa in var.storage_accounts :
      sa.public_network_access == "Disabled"
    ])
    error_message = "public_network_access must be 'Disabled' (private-access-only posture)."
  }
}

variable "storage_containers" {
  description = "Map of container key -> configuration."
  type = map(object({
    name                  = string
    storage_account_key   = string
    container_access_type = string
  }))
  default = {}

  validation {
    condition = alltrue([
      for key, c in var.storage_containers :
      c.container_access_type == "private"
    ])
    error_message = "container_access_type must be 'private'."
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

variable "prevent_destroy" {
  description = "When true, Terraform refuses to destroy any storage account managed by this module."
  type        = bool
  default     = true
}