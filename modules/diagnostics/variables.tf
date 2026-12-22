# ============================================================
# DIAGNOSTIC SETTINGS VARIABLES
# ============================================================

variable "log_analytics_workspace_id" {
  description = "Log Analytics Workspace resource ID for diagnostic settings."
  type        = string
  validation {
    condition     = length(trimspace(var.log_analytics_workspace_id)) > 0
    error_message = "log_analytics_workspace_id must not be empty."
  }
  validation {
    condition     = can(regex("^/subscriptions/", var.log_analytics_workspace_id))
    error_message = "log_analytics_workspace_id must be a valid Azure resource ID starting with /subscriptions/."
  }
}

variable "diagnostic_settings" {
  description = "Azure Monitor Diagnostic Settings configuration."
  type = map(object({
    name               = string
    target_resource_id = string # Required: must be a valid Azure resource ID, resolved by the caller before passing
    metrics = list(object({
      name                     = string
      enabled                  = optional(bool, true)
      retention_policy_enabled = optional(bool, false)
      retention_policy_days    = optional(number, 30)
    }))
    logs = list(object({
      name                     = string
      enabled                  = optional(bool, true)
      retention_policy_enabled = optional(bool, false)
      retention_policy_days    = optional(number, 30)
    }))
  }))
  default = {}
  validation {
    condition     = length(var.diagnostic_settings) > 0
    error_message = "At least one Diagnostic Setting must be defined."
  }
  validation {
    condition = alltrue([for key, ds in var.diagnostic_settings :
      length(trimspace(ds.target_resource_id)) > 0 && can(regex("^/subscriptions/", ds.target_resource_id))
    ])
    error_message = "Each diagnostic setting must define a non-empty target_resource_id starting with /subscriptions/."
  }
}

variable "common_tags" {
  description = "Governance tags applied to all resources."
  type        = map(string)
  default     = {}
}
