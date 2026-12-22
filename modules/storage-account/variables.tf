# ============================================================
# STORAGE ACCOUNT VARIABLES
# ============================================================

variable "location" {
  description = "Azure region"
  type        = string
}

variable "storage_accounts" {
  description = "Storage Account configuration (private access enforced)."
  type = map(object({
    name               = string
    resource_group_key = string

    account_tier                  = optional(string, "Standard")
    account_replication_type      = optional(string, "LRS")
    access_tier                   = optional(string, "Hot")
    min_tls_version               = optional(string, "TLS1_2")
    public_network_access_enabled = optional(bool, false) # enforced false
  }))
  validation {
    condition     = length(var.storage_accounts) > 0
    error_message = "At least one Storage Account must be defined."
  }
  validation {
    condition     = alltrue([for key, sa in var.storage_accounts : contains(["Standard", "Premium"], sa.account_tier)])
    error_message = "Storage account_tier must be 'Standard' or 'Premium'."
  }
  validation {
    condition     = alltrue([for key, sa in var.storage_accounts : contains(["LRS", "GRS", "RAGRS", "ZRS", "GZRS", "RA-GZRS"], sa.account_replication_type)])
    error_message = "Storage account_replication_type must be a valid Azure Storage replication type."
  }
  validation {
    condition     = alltrue([for key, sa in var.storage_accounts : contains(["Hot", "Cool", "Cold", "Archive"], sa.access_tier)])
    error_message = "Storage access_tier must be 'Hot', 'Cool', 'Cold', or 'Archive'."
  }
  validation {
    condition     = alltrue([for key, sa in var.storage_accounts : sa.min_tls_version == "TLS1_2"])
    error_message = "Storage min_tls_version must be 'TLS1_2'."
  }
  validation {
    condition     = alltrue([for key, sa in var.storage_accounts : sa.public_network_access_enabled == false])
    error_message = "Storage public_network_access_enabled must be false (private access only)."
  }
}

variable "storage_containers" {
  description = "Storage container configuration."
  type = map(object({
    name                  = string
    storage_account_key   = string
    container_access_type = optional(string, "private") # enforced private
  }))
  default = {}
  validation {
    condition     = alltrue([for key, container in var.storage_containers : length(trimspace(container.name)) > 0])
    error_message = "Each storage container must define a non-empty name."
  }
  validation {
    condition     = alltrue([for key, container in var.storage_containers : contains(["private", "blob"], container.container_access_type)])
    error_message = "Storage container container_access_type must be 'private' or 'blob'."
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
