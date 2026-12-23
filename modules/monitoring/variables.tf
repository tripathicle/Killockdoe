# ============================================================
# MONITORING MODULE — INPUT VARIABLES
# ============================================================

variable "log_analytics_workspace_name" {
  description = "Log Analytics workspace name. Azure naming: 4-63 chars, lowercase alphanumeric and hyphens."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]{2,61}[a-z0-9]$", var.log_analytics_workspace_name))
    error_message = "Log Analytics workspace name must be 4-63 chars, lowercase alphanumeric and hyphens, cannot start/end with hyphen."
  }
}

variable "log_analytics_workspace_resource_group_key" {
  description = "Resource group key for Log Analytics."
  type        = string
}

variable "log_analytics_sku" {
  description = "Log Analytics SKU."
  type        = string
  default     = "PerGB2018"

  validation {
    condition     = contains(["PerGB2018", "PerNode", "Standalone", "CapacityReservation", "LACluster", "Unlimited"], var.log_analytics_sku)
    error_message = "log_analytics_sku must be PerGB2018, PerNode, Standalone, CapacityReservation, LACluster, or Unlimited."
  }
}

variable "log_analytics_retention_in_days" {
  description = "Log Analytics retention in days (30-730)."
  type        = number
  default     = 30

  validation {
    condition     = var.log_analytics_retention_in_days >= 30 && var.log_analytics_retention_in_days <= 730
    error_message = "log_analytics_retention_in_days must be between 30 and 730."
  }
}

variable "application_insights_name" {
  description = "Application Insights name."
  type        = string
}

variable "application_insights_resource_group_key" {
  description = "Resource group key for Application Insights."
  type        = string
}

variable "application_insights_application_type" {
  description = "Application Insights application type."
  type        = string
  default     = "web"

  validation {
    condition     = contains(["web", "other", "java", "Node.JS", "ios", "MobileCenter", "phone", "store"], var.application_insights_application_type)
    error_message = "application_insights_application_type must be a valid Azure Application Insights type."
  }
}

variable "application_insights_retention_in_days" {
  description = "Application Insights retention in days. Valid values: 30, 60, 90, 120, 180, 270, 365, 550, 730."
  type        = number
  default     = 90

  validation {
    condition     = contains([30, 60, 90, 120, 180, 270, 365, 550, 730], var.application_insights_retention_in_days)
    error_message = "application_insights_retention_in_days must be one of: 30, 60, 90, 120, 180, 270, 365, 550, 730."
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