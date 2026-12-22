# ============================================================
# RESOURCE GROUP VARIABLES
# ============================================================

variable "resource_groups" {
  description = "Resource Groups to create."
  type = map(object({
    name     = string
    location = string
  }))
  validation {
    condition     = length(var.resource_groups) > 0
    error_message = "At least one Resource Group must be defined."
  }
  validation {
    condition     = alltrue([for key, rg in var.resource_groups : length(trimspace(rg.name)) > 0])
    error_message = "Each Resource Group name must be non-empty."
  }
  validation {
    condition     = alltrue([for key, rg in var.resource_groups : length(trimspace(rg.location)) > 0])
    error_message = "Each Resource Group location must be non-empty."
  }
  validation {
    condition     = alltrue([for key, rg in var.resource_groups : can(regex("^[a-z0-9-]+$", rg.name))])
    error_message = "Resource Group names must be lowercase alphanumeric with hyphens only (max 90 chars)."
  }
  validation {
    condition     = alltrue([for key, rg in var.resource_groups : length(rg.name) <= 90])
    error_message = "Resource Group names must be 90 characters or less."
  }
}

variable "tags" {
  description = "Common tags applied to all resources."
  type        = map(string)
  default     = {}
}
