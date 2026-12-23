# ============================================================
# RESOURCE GROUP MODULE — INPUT VARIABLES
# ============================================================

variable "resource_groups" {
  description = "Map of resource group key -> { name, location }. Keys are logical identifiers used by downstream modules."
  type = map(object({
    name     = string
    location = string
  }))

  validation {
    condition     = length(var.resource_groups) > 0
    error_message = "At least one Resource Group must be defined."
  }

  validation {
    condition = alltrue([
      for key, rg in var.resource_groups :
      length(trimspace(rg.name)) > 0
    ])
    error_message = "Every Resource Group must define a non-empty name."
  }

  validation {
    condition = alltrue([
      for key, rg in var.resource_groups :
      length(trimspace(rg.location)) > 0
    ])
    error_message = "Every Resource Group must define a non-empty location."
  }

  validation {
    condition = alltrue([
      for key, rg in var.resource_groups :
      can(regex("^[a-zA-Z0-9._-]+$", rg.name))
    ])
    error_message = "Resource Group names must contain only alphanumeric characters, underscores, hyphens, and periods."
  }

  validation {
    condition = alltrue([
      for key, rg in var.resource_groups :
      length(rg.name) <= 90
    ])
    error_message = "Resource Group names must be 90 characters or fewer (Azure limit)."
  }

  validation {
    condition = alltrue([
      for key, rg in var.resource_groups :
      !endswith(rg.name, ".")
    ])
    error_message = "Resource Group names must not end with a period."
  }
}

variable "common_tags" {
  description = "Governance tags applied to all Resource Groups (Environment, Owner, CostCenter, Application, ManagedBy)."
  type        = map(string)
  default     = {}

  validation {
    condition = alltrue([
      for k, v in var.common_tags :
      length(trimspace(v)) > 0
    ])
    error_message = "All common tag values must be non-empty strings."
  }
}

variable "prevent_destroy" {
  description = "When true, Terraform refuses to destroy any Resource Group managed by this module. Set to false only for ephemeral/dev environments where teardown is expected."
  type        = bool
  default     = true
}