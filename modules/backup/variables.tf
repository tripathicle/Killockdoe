# ============================================================
# AZURE BACKUP MODULE — INPUT VARIABLES
# ============================================================

variable "recovery_services_vault_name" {
  description = "Recovery Services Vault name."
  type        = string
}

variable "recovery_services_vault_resource_group_key" {
  description = "Resource group key for the vault."
  type        = string
}

variable "backup_policy_name" {
  description = "VM Backup Policy name."
  type        = string
  default     = "daily-24h-retention"
}

variable "backup_policy_type" {
  description = "Backup policy type: V1 (Standard) or V2 (Enhanced)."
  type        = string
  default     = "V1"
}

variable "backup_timezone" {
  description = "Backup timezone."
  type        = string
  default     = "Central European Standard Time"
}

variable "backup_frequency" {
  description = "Backup frequency: Daily or Weekly."
  type        = string
  default     = "Daily"
}

variable "backup_time" {
  description = "Backup time (HH:MM)."
  type        = string
  default     = "01:00"
}

variable "backup_weekdays" {
  description = "Weekdays for weekly/monthly/yearly retention."
  type        = list(string)
  default     = ["Sunday"]
}

variable "backup_week_of_month" {
  description = "Week of month for monthly/yearly retention."
  type        = string
  default     = "First"
}

variable "backup_month" {
  description = "Month for yearly retention."
  type        = string
  default     = "January"
}

variable "retention_daily_count" {
  description = "Daily retention count (days)."
  type        = number
  default     = 30
}

variable "retention_weekly_count" {
  description = "Weekly retention count (weeks). Set 0 to disable."
  type        = number
  default     = 4
}

variable "retention_monthly_count" {
  description = "Monthly retention count (months). Set 0 to disable."
  type        = number
  default     = 0
}

variable "retention_yearly_count" {
  description = "Yearly retention count (years). Set 0 to disable."
  type        = number
  default     = 0
}

variable "vm_backup_protection" {
  description = "Map of VM key -> { name, resource_group_key, vm_id }. vm_id injected in main.tf."
  type = map(object({
    name               = string
    resource_group_key = string
    vm_id              = string
  }))
  default = {}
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