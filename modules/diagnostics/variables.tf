# ============================================================
# DIAGNOSTIC SETTINGS MODULE — INPUT VARIABLES
# ============================================================

variable "log_analytics_workspace_id" {
  description = "Log Analytics Workspace resource ID for diagnostic settings."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/", var.log_analytics_workspace_id))
    error_message = "log_analytics_workspace_id must be a valid Azure resource ID."
  }
}

variable "diagnostic_settings" {
  description = "Map of Diagnostic Setting key -> configuration."
  type = map(object({
    name                         = string
    target_resource_id           = string
    log_analytics_destination_type = optional(string, "Dedicated")

    metrics = list(object({
      category = string
    }))

    logs = list(object({
      category       = optional(string, null)
      category_group = optional(string, null)
    }))
  }))
  default = {}

  validation {
    condition     = length(var.diagnostic_settings) > 0
    error_message = "At least one Diagnostic Setting must be defined."
  }

  validation {
    condition = alltrue([
      for key, ds in var.diagnostic_settings :
      length(trimspace(ds.target_resource_id)) > 0
    ])
    error_message = "Every diagnostic setting must define a non-empty target_resource_id."
  }

  validation {
    condition = alltrue([
      for key, ds in var.diagnostic_settings :
      contains(["Dedicated", "AzureDiagnostics"], ds.log_analytics_destination_type)
    ])
    error_message = "log_analytics_destination_type must be 'Dedicated' or 'AzureDiagnostics'."
  }

  validation {
    condition = alltrue([
      for key, ds in var.diagnostic_settings :
      alltrue([
        for log in ds.logs :
        try(log.category, null) != null || try(log.category_group, null) != null
      ])
    ])
    error_message = "Each log entry must define either category or category_group."
  }
}

variable "common_tags" {
  description = "Governance tags applied to all resources."
  type        = map(string)
  default     = {}
}