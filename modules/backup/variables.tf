# ============================================================
# BACKUP VARIABLES
# ============================================================

variable "location" {
  description = "Azure region"
  type        = string
}

variable "recovery_services_vault_name" {
  description = "Recovery Services Vault name"
  type        = string
  validation {
    condition     = length(trimspace(var.recovery_services_vault_name)) > 0
    error_message = "Recovery Services Vault name must not be empty."
  }
}

variable "recovery_services_vault_resource_group_key" {
  description = "Resource group key for the vault"
  type        = string
  validation {
    condition     = length(trimspace(var.recovery_services_vault_resource_group_key)) > 0
    error_message = "recovery_services_vault_resource_group_key must not be empty."
  }
}

variable "backup_policy_name" {
  description = "Backup policy name"
  type        = string
  default     = "daily-24h-retention"
  validation {
    condition     = length(trimspace(var.backup_policy_name)) > 0
    error_message = "Backup policy name must not be empty."
  }
}

variable "backup_timezone" {
  description = "Backup timezone (e.g., Central European Standard Time)"
  type        = string
  default     = "Central European Standard Time"
}

variable "backup_time" {
  description = "Backup time (HH:MM)"
  type        = string
  default     = "01:00"
  validation {
    condition     = can(regex("^([0-1]?[0-9]|2[0-3]):[0-5][0-9]$", var.backup_time))
    error_message = "Backup time must be in HH:MM format (24-hour)."
  }
}

variable "backup_weekday" {
  description = "Backup day of week (e.g., Monday)"
  type        = string
  default     = "Monday"
}

variable "backup_week_of_month" {
  description = "Week of month for monthly/yearly retention"
  type        = string
  default     = "First"
}

variable "backup_month" {
  description = "Month for yearly retention"
  type        = string
  default     = "January"
}

variable "retention_daily_count" {
  description = "Daily retention count (days)"
  type        = number
  default     = 30
  validation {
    condition     = var.retention_daily_count >= 1 && var.retention_daily_count <= 9999
    error_message = "Daily retention count must be between 1 and 9999 days."
  }
}

variable "retention_weekly_count" {
  description = "Weekly retention count (weeks)"
  type        = number
  default     = 4
  validation {
    condition     = var.retention_weekly_count >= 1 && var.retention_weekly_count <= 52
    error_message = "Weekly retention count must be between 1 and 52 weeks."
  }
}

variable "retention_monthly_count" {
  description = "Monthly retention count (months)"
  type        = number
  default     = 3
  validation {
    condition     = var.retention_monthly_count >= 1 && var.retention_monthly_count <= 999
    error_message = "Monthly retention count must be between 1 and 999 months."
  }
}

variable "retention_yearly_count" {
  description = "Yearly retention count (years)"
  type        = number
  default     = 1
  validation {
    condition     = var.retention_yearly_count >= 1 && var.retention_yearly_count <= 999
    error_message = "Yearly retention count must be between 1 and 999 years."
  }
}

variable "rpo_hours" {
  description = "Recovery Point Objective in hours"
  type        = number
  default     = 24
  validation {
    condition     = var.rpo_hours >= 1 && var.rpo_hours <= 9999
    error_message = "RPO must be between 1 and 9999 hours."
  }
}

variable "rto_hours" {
  description = "Recovery Time Objective in hours"
  type        = number
  default     = 4
  validation {
    condition     = var.rto_hours >= 1 && var.rto_hours <= 9999
    error_message = "RTO must be between 1 and 9999 hours."
  }
}

variable "vm_backup_protection" {
  description = "VMs to enable backup for"
  type = map(object({
    name               = string
    resource_group_key = string
    vm_id              = string # resolved from module outputs (static at plan time)
  }))
  default = {}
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
