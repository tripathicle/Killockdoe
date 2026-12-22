# ============================================================
# MONITORING VARIABLES
# ============================================================

variable "location" {
  description = "Azure region"
  type        = string
}

variable "log_analytics_workspace_name" {
  description = "Log Analytics workspace name. Azure naming: lowercase alphanumeric, max 63 chars."
  type        = string
  validation {
    condition     = length(trimspace(var.log_analytics_workspace_name)) > 0 && can(regex("^[a-z0-9]+$", var.log_analytics_workspace_name)) && length(var.log_analytics_workspace_name) <= 63
    error_message = "Log Analytics workspace name must be lowercase alphanumeric, max 63 chars."
  }
}

variable "log_analytics_workspace_resource_group_key" {
  description = "Resource group key for Log Analytics."
  type        = string
  validation {
    condition     = length(trimspace(var.log_analytics_workspace_resource_group_key)) > 0
    error_message = "log_analytics_workspace_resource_group_key must not be empty."
  }
}

variable "log_analytics_sku" {
  description = "Log Analytics SKU"
  type        = string
  default     = "PerGB2018"
  validation {
    condition     = contains(["PerGB2018", "PerNode", "Standalone"], var.log_analytics_sku)
    error_message = "Log Analytics SKU must be 'PerGB2018', 'PerNode', or 'Standalone'."
  }
}

variable "log_analytics_retention_in_days" {
  description = "Log Analytics retention in days"
  type        = number
  default     = 30
  validation {
    condition     = var.log_analytics_retention_in_days >= 30 && var.log_analytics_retention_in_days <= 730
    error_message = "Log Analytics retention must be between 30 and 730 days."
  }
}

variable "application_insights_name" {
  description = "Application Insights name"
  type        = string
  validation {
    condition     = length(trimspace(var.application_insights_name)) > 0
    error_message = "Application Insights name must not be empty."
  }
}

variable "application_insights_resource_group_key" {
  description = "Resource group key for Application Insights."
  type        = string
  validation {
    condition     = length(trimspace(var.application_insights_resource_group_key)) > 0
    error_message = "application_insights_resource_group_key must not be empty."
  }
}

variable "application_insights_application_type" {
  description = "Application Insights application type"
  type        = string
  default     = "web"
  validation {
    condition     = contains(["web", "other"], var.application_insights_application_type)
    error_message = "Application Insights application_type must be 'web' or 'other'."
  }
}

variable "application_insights_retention_in_days" {
  description = "Application Insights retention in days"
  type        = number
  default     = 90
  validation {
    condition     = var.application_insights_retention_in_days >= 30 && var.application_insights_retention_in_days <= 730
    error_message = "Application Insights retention must be between 30 and 730 days."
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
