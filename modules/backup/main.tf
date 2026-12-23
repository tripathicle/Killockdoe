# ============================================================
# AZURE BACKUP MODULE — AzureRM 5.16.0
# ============================================================
# Recovery Services Vault + VM Backup Policy + VM Protection.
#
# AzureRM 5.x note:
#   soft_delete_enabled REMOVED from azurerm_recovery_services_vault.
#   Soft delete is always enabled by Azure "secure by default".
# ============================================================

resource "azurerm_recovery_services_vault" "this" {
  name                = var.recovery_services_vault_name
  location            = var.resource_groups[var.recovery_services_vault_resource_group_key].location
  resource_group_name = var.resource_groups[var.recovery_services_vault_resource_group_key].name

  sku = "Standard"

  tags = var.common_tags

  lifecycle {
    precondition {
      condition     = contains(keys(var.resource_groups), var.recovery_services_vault_resource_group_key)
      error_message = "recovery_services_vault_resource_group_key '${var.recovery_services_vault_resource_group_key}' does not exist."
    }
  }
}

resource "azurerm_backup_policy_vm" "this" {
  name                = var.backup_policy_name
  resource_group_name = var.resource_groups[var.recovery_services_vault_resource_group_key].name
  recovery_vault_name = azurerm_recovery_services_vault.this.name

  policy_type = var.backup_policy_type
  timezone    = var.backup_timezone

  backup {
    frequency = var.backup_frequency
    time      = var.backup_time
  }

  retention_daily {
    count = var.retention_daily_count
  }

  dynamic "retention_weekly" {
    for_each = var.retention_weekly_count > 0 ? [1] : []
    content {
      count    = var.retention_weekly_count
      weekdays = var.backup_weekdays
    }
  }

  dynamic "retention_monthly" {
    for_each = var.retention_monthly_count > 0 ? [1] : []
    content {
      count    = var.retention_monthly_count
      weekdays = var.backup_weekdays
      weeks    = [var.backup_week_of_month]
    }
  }

  dynamic "retention_yearly" {
    for_each = var.retention_yearly_count > 0 ? [1] : []
    content {
      count    = var.retention_yearly_count
      weekdays = var.backup_weekdays
      weeks    = [var.backup_week_of_month]
      months   = [var.backup_month]
    }
  }

  lifecycle {
    precondition {
      condition     = contains(["V1", "V2"], var.backup_policy_type)
      error_message = "backup_policy_type must be 'V1' or 'V2'."
    }

    precondition {
      condition     = contains(["Daily", "Weekly"], var.backup_frequency)
      error_message = "backup_frequency must be 'Daily' or 'Weekly'."
    }
  }
}

resource "azurerm_backup_protected_vm" "this" {
  for_each = var.vm_backup_protection

  resource_group_name = var.resource_groups[each.value.resource_group_key].name
  recovery_vault_name = azurerm_recovery_services_vault.this.name

  source_vm_id     = each.value.vm_id
  backup_policy_id = azurerm_backup_policy_vm.this.id

  lifecycle {
    precondition {
      condition     = length(trimspace(each.value.vm_id)) > 0
      error_message = "vm_id must not be empty."
    }

    precondition {
      condition     = contains(keys(var.resource_groups), each.value.resource_group_key)
      error_message = "resource_group_key '${each.value.resource_group_key}' does not exist."
    }
  }
}